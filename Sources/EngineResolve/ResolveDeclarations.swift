import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func collectDeclarations(_ tree: SourceFileSyntax) {
        let declarations = tree.statements.compactMap { item -> DeclSyntax? in
            if case .decl(let declaration) = item.item { return declaration }
            return nil
        }
        let declaredTypes = Set(declarations.compactMap { declaration -> String? in
            declaration.as(StructDeclSyntax.self)?.name.text ?? declaration.as(EnumDeclSyntax.self)?.name.text
        })
        declareNominalNames(declarations, declaredTypes: declaredTypes)
        resolveNominalShapes(declarations)
        rejectInfiniteLayouts(declarations)
        declareFunctionSignatures(declarations)
        resolveStaticInitializers()
        resolveParameterDefaults()
        resolveFieldDefaults()
        rejectDefaultValuesThatContainThemselves()
        checkViewConformances()
        checkIdentifiableConformances()
        checkEnumConformances()
        checkEquatableConformances()
    }

    private func declareNominalNames(_ declarations: [DeclSyntax], declaredTypes: Set<String>) {
        for declaration in declarations {
            if let node = declaration.as(StructDeclSyntax.self) {
                let name = node.name.text
                let conformances = declaredConformances(node.inheritanceClause, declaredTypes: declaredTypes, isEnum: false)
                let conformsToView = conformances.view
                let conformsToIdentifiable = conformances.identifiable
                rejectUnsupportedModifiers(node.modifiers, allowing: [])
                rejectNominalFeatures(node.genericParameterClause, node.genericWhereClause, node.attributes, position(of: node))
                reportUnsupportedConformances(conformances, at: position(of: node))
                rejectDuplicateType(name, at: position(of: node))
                let structure = StructDecl(name: name)
                structs[name] = structure
                if conformsToView {
                    viewStructs[ObjectIdentifier(structure)] = position(of: node)
                }
                if conformsToIdentifiable {
                    identifiableStructs[ObjectIdentifier(structure)] = position(of: node)
                    identifiableAccess[ObjectIdentifier(structure)] = topLevelAccessRank(node.modifiers)
                }
                members[ObjectIdentifier(structure)] = NominalMembers()
                registerStructConformances(conformances, of: structure, at: position(of: node))
            } else if let node = declaration.as(EnumDeclSyntax.self) {
                let name = node.name.text
                let conformances = declaredConformances(node.inheritanceClause, declaredTypes: declaredTypes, isEnum: true)
                rejectUnsupportedModifiers(node.modifiers, allowing: [])
                rejectNominalFeatures(node.genericParameterClause, node.genericWhereClause, node.attributes, position(of: node))
                reportUnsupportedConformances(conformances, at: position(of: node))
                rejectDuplicateType(name, at: position(of: node))
                let enumeration = EnumDecl(name: name)
                enums[name] = enumeration
                members[ObjectIdentifier(enumeration)] = NominalMembers()
                registerEnumConformances(conformances, of: enumeration, modifiers: node.modifiers, at: position(of: node))
            }
        }
    }

    func isViewBuilderAttribute(_ attributes: AttributeListSyntax) -> Bool {
        attributes.count == 1 && text(of: attributes) == "@ViewBuilder"
    }

    private func isViewBuilderHelper(_ node: VariableDeclSyntax, in structure: StructDecl) -> Bool {
        guard isViewBuilderAttribute(node.attributes), viewStructs[ObjectIdentifier(structure)] != nil,
              node.bindings.count == 1, let binding = node.bindings.first, binding.accessorBlock != nil,
              let annotation = binding.typeAnnotation?.type else {
            return false
        }
        return text(of: annotation) == "some View"
    }

    private func rejectDuplicateType(_ name: String, at position: Int32) {
        if structs[name] != nil || enums[name] != nil {
            report(.ambiguous, at: position, item: "invalid redeclaration of '\(name)'")
        }
    }

    private func rejectNominalFeatures(
        _ generics: GenericParameterClauseSyntax?,
        _ whereClause: GenericWhereClauseSyntax?,
        _ attributes: AttributeListSyntax,
        _ position: Int32
    ) {
        if generics != nil {
            report(.unsupportedSyntax, at: position, item: "generic type declaration")
        }
        if let whereClause {
            report(.unsupportedSyntax, at: position, item: "where clause \(text(of: whereClause))")
        }
        if !attributes.isEmpty {
            report(.unsupportedSyntax, at: position, item: "attribute \(text(of: attributes))")
        }
    }

    private func resolveNominalShapes(_ declarations: [DeclSyntax]) {
        for declaration in declarations {
            if let node = declaration.as(StructDeclSyntax.self), let structure = structs[node.name.text] {
                for member in node.memberBlock.members {
                    resolveStoredProperty(member.decl, in: structure)
                }
            } else if let node = declaration.as(EnumDeclSyntax.self), let enumeration = enums[node.name.text] {
                var elements: [(EnumCaseElementSyntax, EnumCaseDecl)] = []
                for member in node.memberBlock.members {
                    elements += resolveEnumCases(member.decl, in: enumeration)
                }
                synthesizeRawValues(of: enumeration, from: elements)
                synthesizeCaseFunctions(of: enumeration)
            }
        }
    }

    private func resolveStoredProperty(_ declaration: DeclSyntax, in structure: StructDecl) {
        guard let node = declaration.as(VariableDeclSyntax.self), !isStatic(node.modifiers) else { return }
        rejectUnsupportedModifiers(node.modifiers, allowing: [])
        if isStateDeclaration(node) {
            resolveStateProperty(node, in: structure)
            return
        }
        if !node.attributes.isEmpty, !isViewBuilderHelper(node, in: structure) {
            report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
        }
        for binding in node.bindings where binding.accessorBlock == nil {
            guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
                report(.unsupportedSyntax, at: position(of: binding), item: "pattern in property declaration")
                continue
            }
            let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var)
            let name = identifier.identifier.text
            let clashesWithState = name.hasPrefix("_")
                && structure.fields.contains { $0.isStateBox && $0.name == String(name.dropFirst()) }
            if structure.fields.contains(where: { $0.name == name }) || clashesWithState {
                report(.ambiguous, at: position(of: binding), item: "invalid redeclaration of '\(name)'")
                continue
            }
            do {
                let annotated = try binding.typeAnnotation.map { try resolveType($0.type) }
                let initializer = binding.initializer?.value
                guard annotated != nil || initializer != nil else {
                    throw failure(.ambiguous, at: position(of: binding), item: "property '\(name)' needs a type annotation")
                }
                let hasImplicitNil = initializer == nil && isMutable && annotated.map(isOptionalType) == true
                let field = StructField(
                    name: name,
                    isMutable: isMutable,
                    type: annotated ?? solver.fresh(),
                    hasDefault: initializer != nil || hasImplicitNil
                )
                field.isPrivate = hasModifier("private", node.modifiers)
                field.accessRank = accessRank(node.modifiers)
                structure.fields.append(field)
                if let initializer {
                    pendingFieldDefaults.append(PendingFieldDefault(owner: structure, field: field, value: initializer, isAnnotated: annotated != nil))
                } else if hasImplicitNil {
                    field.defaultValue = Expr(.nilLiteral, type: field.type, position: position(of: binding))
                }
            } catch {
                structure.fields.append(StructField(name: name, isMutable: isMutable, type: solver.freshPoison(), hasDefault: true))
            }
        }
    }

    private func isOptionalType(_ type: TypeRef) -> Bool {
        if case .optional = type { return true }
        return false
    }

    private func resolveFieldDefaults() {
        defer { fieldDefaultOwner = nil }
        for pending in pendingFieldDefaults {
            fieldDefaultOwner = pending.owner
            let start = solver.variableCount
            do {
                var type = pending.field.type
                if case .stateBox(let value) = type { type = value }
                let value = try initialValue(pending.value, of: pending.field.name, declared: type, isAnnotated: pending.isAnnotated)
                pending.field.defaultValue = pending.field.isStateBox
                    ? stateSlot(pending.field, in: pending.owner, defaultValue: value)
                    : value
                resolvedDefaultValues.append(value)
                if pending.field.isStateBox {
                    deferredChecks.append(.inferred(type, item: pending.field.name, position: position(of: pending.value)))
                }
            } catch {
                deferredChecks.removeAll()
            }
            finishStatement(typeVariablesFrom: start)
        }
        pendingFieldDefaults = []
    }

    private func resolveEnumCases(_ declaration: DeclSyntax, in enumeration: EnumDecl) -> [(EnumCaseElementSyntax, EnumCaseDecl)] {
        guard let node = declaration.as(EnumCaseDeclSyntax.self) else { return [] }
        var resolved: [(EnumCaseElementSyntax, EnumCaseDecl)] = []
        if !node.modifiers.isEmpty || !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: position(of: node), item: "enum case with modifiers or attributes")
        }
        for element in node.elements {
            let caseName = unbacktickedCaseName(element.name.text)
            if enumeration.cases.contains(where: { $0.name == caseName }) {
                report(.ambiguous, at: position(of: element), item: "invalid redeclaration of '\(caseName)'")
                continue
            }
            var payload: [EnumPayloadField] = []
            for parameter in element.parameterClause?.parameters ?? [] {
                do {
                    let label = parameter.firstName.flatMap { $0.tokenKind == .wildcard ? nil : $0.text }
                    payload.append(EnumPayloadField(label: label, type: try resolveType(parameter.type)))
                    if parameter.defaultValue != nil {
                        report(.unsupportedSyntax, at: position(of: parameter), item: "default value in enum case")
                    }
                } catch {
                    payload.append(EnumPayloadField(label: nil, type: solver.freshPoison()))
                }
            }
            let enumCase = EnumCaseDecl(name: caseName, index: enumeration.cases.count, payload: payload)
            enumeration.cases.append(enumCase)
            resolved.append((element, enumCase))
        }
        return resolved
    }

    func unbacktickedCaseName(_ name: String) -> String {
        name.count > 2 && name.hasPrefix("`") && name.hasSuffix("`") ? String(name.dropFirst().dropLast()) : name
    }

    private func rejectInfiniteLayouts(_ declarations: [DeclSyntax]) {
        for declaration in declarations {
            var type: TypeRef?
            var name = ""
            if let node = declaration.as(StructDeclSyntax.self), let structure = structs[node.name.text] {
                type = .structure(structure)
                name = structure.name
            } else if let node = declaration.as(EnumDeclSyntax.self), let enumeration = enums[node.name.text] {
                type = .enumeration(enumeration)
                name = enumeration.name
            }
            guard let type else { continue }
            var visited: Set<TypeRef> = []
            if storedTypes(of: type).contains(where: { containsByValue(type, in: $0, visited: &visited) }) {
                report(.unsupportedType, at: position(of: declaration), item: "'\(name)' contains itself by value")
                poisonRecursiveStorage(of: type)
            }
        }
    }

    private func storedTypes(of type: TypeRef) -> [TypeRef] {
        switch type {
        case .structure(let structure):
            structure.fields.map { field in
                if case .stateBox(let value) = field.type { return value }
                return field.type
            }
        case .enumeration(let enumeration):
            enumeration.cases.flatMap { $0.payload.map(\.type) }
        default:
            []
        }
    }

    private func containsByValue(_ target: TypeRef, in candidate: TypeRef, visited: inout Set<TypeRef>) -> Bool {
        var type = solver.shallow(candidate)
        while case .optional(let wrapped) = type {
            type = solver.shallow(wrapped)
        }
        if type == target { return true }
        guard visited.insert(type).inserted else { return false }
        return storedTypes(of: type).contains { containsByValue(target, in: $0, visited: &visited) }
    }

    private func poisonRecursiveStorage(of type: TypeRef) {
        switch type {
        case .structure(let structure):
            structure.fields = []
        case .enumeration(let enumeration):
            enumeration.cases.forEach { $0.payload = [] }
        default:
            break
        }
    }

    private func declareFunctionSignatures(_ declarations: [DeclSyntax]) {
        for declaration in declarations {
            if let node = declaration.as(FunctionDeclSyntax.self) {
                declareFunction(node, owner: nil)
            } else if let node = declaration.as(StructDeclSyntax.self), let structure = structs[node.name.text] {
                declareMembers(node.memberBlock, owner: .structure(structure))
                addMemberwiseInitializer(for: structure)
            } else if let node = declaration.as(EnumDeclSyntax.self), let enumeration = enums[node.name.text] {
                declareMembers(node.memberBlock, owner: .enumeration(enumeration))
            } else if let node = declaration.as(ExtensionDeclSyntax.self) {
                declareExtension(node)
            }
        }
    }

    private func declareExtension(_ node: ExtensionDeclSyntax) {
        let at = position(of: node)
        guard let extended = node.extendedType.as(IdentifierTypeSyntax.self), extended.genericArgumentClause == nil else {
            report(.unsupportedSyntax, at: at, item: "extension of \(text(of: node.extendedType))")
            return
        }
        let name = extended.name.text
        let owner: TypeRef
        if let structure = structs[name] {
            owner = .structure(structure)
        } else if let enumeration = enums[name] {
            owner = .enumeration(enumeration)
        } else if knownUnsupportedTypes.contains(name) || ["Int", "Double", "Bool", "String", "Array", "Optional"].contains(name)
                    || (importsSwiftUI && (swiftUIViewNames.contains(name) || firstClassValueTypes.contains(name) || name == "View")) {
            report(.unsupportedSyntax, at: at, item: "extension of \(name)", alternative: "extend a type the program declares, or write a function")
            return
        } else {
            report(.unknownName, at: position(of: extended), item: name)
            return
        }
        if let modifier = node.modifiers.first {
            report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))' on an extension", alternative: "put the access level on each member")
        }
        if let inheritance = node.inheritanceClause {
            report(.unsupportedSyntax, at: at, item: "conformance \(text(of: inheritance)) in an extension", alternative: "declare the conformance on the type itself")
        }
        if let whereClause = node.genericWhereClause {
            report(.unsupportedSyntax, at: at, item: "where clause \(text(of: whereClause))")
        }
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))")
        }
        declareMembers(node.memberBlock, owner: owner, isExtension: true)
    }

    private func declareMembers(_ block: MemberBlockSyntax, owner: TypeRef, isExtension: Bool = false) {
        for member in block.members {
            switch member.decl.as(DeclSyntaxEnum.self) {
            case .functionDecl(let node) where isStatic(node.modifiers):
                declareFunction(node, owner: owner, isStatic: true)
            case .functionDecl(let node):
                declareFunction(node, owner: owner)
            case .initializerDecl(let node):
                declareInitializer(node, owner: owner, keepsMemberwiseInitializer: isExtension)
            case .variableDecl(let node) where isStatic(node.modifiers):
                rejectUnsupportedModifiers(node.modifiers, allowing: ["static"])
                declareStaticProperties(node, owner: owner)
            case .variableDecl(let node):
                if isExtension, node.bindings.contains(where: { $0.accessorBlock == nil }) {
                    report(.typeMismatch, at: position(of: node), item: "extensions must not contain stored properties")
                }
                if isExtension, case .structure(let structure) = owner {
                    rejectUnsupportedModifiers(node.modifiers, allowing: [])
                    if !node.attributes.isEmpty, !isViewBuilderHelper(node, in: structure) {
                        report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
                    }
                }
                declareProperties(node, owner: owner)
            case .enumCaseDecl:
                if case .structure = owner {
                    report(.unsupportedSyntax, at: position(of: member), item: "enum case in a struct")
                } else if isExtension {
                    report(.typeMismatch, at: position(of: member), item: "enum case in an extension")
                }
            default:
                report(.unsupportedSyntax, at: position(of: member), item: "member declaration \(member.decl.kind)")
            }
        }
    }

    private func rejectUnsupportedModifiers(_ modifiers: DeclModifierListSyntax, allowing allowed: Set<String>) {
        let accessLevels: Set<String> = ["private", "fileprivate", "internal", "public"]
        for modifier in modifiers {
            let name = modifier.name.text
            if (!allowed.contains(name) && !accessLevels.contains(name)) || modifier.detail != nil {
                report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))'")
            }
        }
    }

    func accessRank(_ modifiers: DeclModifierListSyntax) -> AccessRank {
        if hasModifier("public", modifiers) { return .public }
        if hasModifier("private", modifiers) { return .private }
        if hasModifier("fileprivate", modifiers) { return .fileprivate }
        return .internal
    }

    func topLevelAccessRank(_ modifiers: DeclModifierListSyntax) -> AccessRank {
        max(accessRank(modifiers), .fileprivate)
    }

    private func hasModifier(_ name: String, _ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == name }
    }

    private func applyAccess(_ modifiers: DeclModifierListSyntax, to function: FunctionDecl) {
        function.isPrivate = hasModifier("private", modifiers)
        function.isBelowInternalAccess = function.isPrivate || hasModifier("fileprivate", modifiers)
    }

    private func declareProperties(_ node: VariableDeclSyntax, owner: TypeRef) {
        var isEnum = false
        if case .enumeration = owner { isEnum = true }
        if isEnum {
            rejectUnsupportedModifiers(node.modifiers, allowing: [])
            if !node.attributes.isEmpty {
                report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
            }
        }
        let computed = Array(node.bindings).filter { $0.accessorBlock != nil }
        if !computed.isEmpty, node.bindings.count > 1 {
            report(.unsupportedSyntax, at: position(of: node), item: "computed property in a list of variables")
        }
        if !computed.isEmpty, node.bindingSpecifier.tokenKind != .keyword(.var) {
            report(.unsupportedSyntax, at: position(of: node), item: "computed property declared with let", alternative: "use var")
        }
        for binding in node.bindings {
            if let accessors = binding.accessorBlock {
                declareComputedProperty(
                    binding,
                    accessors: accessors,
                    owner: owner,
                    modifiers: node.modifiers,
                    isBuilder: isViewBuilderAttribute(node.attributes)
                )
            } else if isEnum {
                report(.unsupportedSyntax, at: position(of: binding), item: "stored property in an enum")
            }
        }
    }

    private func isMutating(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == "mutating" }
    }

    private func declareFunction(_ node: FunctionDeclSyntax, owner: TypeRef?, isStatic: Bool = false) {
        let at = position(of: node)
        let function = FunctionDecl(name: node.name.text, position: at)
        function.parent = nil
        rejectUnsupportedModifiers(node.modifiers, allowing: owner == nil ? [] : (isStatic ? ["static"] : ["mutating"]))
        let returnsView = node.signature.returnClause.map { isViewHelper($0.type, owner: owner) } == true
        if isStatic, returnsView {
            report(.unsupportedSyntax, at: at, item: "static function that returns a view", alternative: "use a view struct")
        }
        let isBuilder = returnsView && isViewBuilderAttribute(node.attributes)
        rejectFunctionFeatures(node, at: at, allowsViewBuilder: isBuilder)
        if returnsView, isMutating(node.modifiers) {
            report(.unsupportedSyntax, at: at, item: "mutating method that returns a view")
        }
        applyAccess(node.modifiers, to: function)
        if isMutating(node.modifiers), case .structure(let structure)? = owner, structure.fields.contains(where: \.isStateBox) {
            report(.unsupportedSyntax, at: at, item: "mutating method in a view with @State")
        }
        allFunctions.append(function)

        let functionScope = Scope(parent: mainScope)
        if case .structure(let structure)? = owner {
            fieldDefaultOwner = structure
        }
        defaultValueOwner = owner
        defer {
            fieldDefaultOwner = nil
            defaultValueOwner = nil
        }
        do {
            try fillSignature(
                of: function,
                node.signature.parameterClause,
                returnsView ? nil : node.signature.returnClause,
                scope: functionScope,
                defersDefaults: true
            )
            if returnsView { function.result = .view }
        } catch {
            function.result = solver.freshPoison()
        }

        if isStatic, let owner {
            functionScope.staticOwner = owner
            staticFunctionOwners[ObjectIdentifier(function)] = owner
            let clashesWithProperty = function.parameters.isEmpty && membersTable(of: owner)?.staticProperties[function.name] != nil
            if clashesWithProperty || isEnumCase(function.name, of: owner) {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(function.name)'")
            }
            rejectDuplicateSignature(of: function, owner: owner, isStatic: true)
            membersTable(of: owner)?.staticMethods[function.name, default: []].append(function)
        } else {
            rejectDuplicateSignature(of: function, owner: owner)
        }
        if isStatic {
        } else if let owner {
            if function.parameters.isEmpty, hasProperty(function.name, owner: owner) || clashesWithStateStorage(function.name, owner: owner) {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(function.name)'")
            }
            prepareSelf(of: function, owner: owner, isMutable: isMutating(node.modifiers), scope: functionScope)
            membersTable(of: owner)?.methods[function.name, default: []].append(function)
        } else {
            globalFunctions[function.name, default: []].append(function)
        }

        guard let body = node.body else {
            report(.unsupportedSyntax, at: at, item: "function without a body")
            return
        }
        deferredBodies.append(DeferredBody { [unowned self] in
            if returnsView {
                viewHelpers.append(function)
                resolveViewBody(of: function, statementsOf: body.statements, scope: functionScope, isBuilder: isBuilder)
            } else {
                resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
            }
        })
    }

    private func rejectDuplicateSignature(of function: FunctionDecl, owner: TypeRef?, isStatic: Bool = false) {
        let labels = function.parameters.map { $0.label ?? "_" }.joined(separator: ":")
        let types = function.parameters.map { solver.describe($0.variable.type) }.joined(separator: ",")
        let ownerName = owner.map(solver.describe) ?? ""
        let signature = "\(isStatic ? "static " : "")\(ownerName).\(function.name)(\(labels))(\(types))\(solver.describe(function.result))"
        if !signatures.insert(signature).inserted {
            report(.ambiguous, at: function.position, item: "invalid redeclaration of '\(function.name)'")
        }
    }

    private func inTypeScope<Value>(of owner: TypeRef?, _ body: () throws -> Value) rethrows -> Value {
        guard let owner else { return try body() }
        let outer = scope
        let typeScope = Scope(parent: mainScope)
        typeScope.staticOwner = owner
        scope = typeScope
        defer { scope = outer }
        return try body()
    }

    private func rejectFunctionFeatures(_ node: FunctionDeclSyntax, at position: Int32, allowsViewBuilder: Bool = false) {
        if node.genericParameterClause != nil || node.genericWhereClause != nil {
            report(.unsupportedSyntax, at: position, item: "generic function")
        }
        if let effects = node.signature.effectSpecifiers, effects.asyncSpecifier != nil || effects.throwsClause != nil {
            report(.unsupportedSyntax, at: position, item: "effect specifier \(text(of: effects))")
        }
        if !node.attributes.isEmpty, !allowsViewBuilder {
            report(.unsupportedSyntax, at: position, item: "attribute \(text(of: node.attributes))")
        }
    }

    private func prepareSelf(of function: FunctionDecl, owner: TypeRef, isMutable: Bool, scope functionScope: Scope) {
        let selfVariable = Variable(name: "self", isMutable: isMutable, type: owner, owner: function)
        function.selfVariable = selfVariable
        function.isMutating = isMutable
        functionScope.variables["self"] = selfVariable
        functionScope.selfVariable = selfVariable
    }

    func fillSignature(
        of function: FunctionDecl,
        _ clause: FunctionParameterClauseSyntax,
        _ returnClause: ReturnClauseSyntax?,
        scope functionScope: Scope,
        defersDefaults: Bool = false
    ) throws {
        for parameter in clause.parameters {
            if parameter.ellipsis != nil {
                throw failure(.unsupportedSyntax, at: position(of: parameter), item: "variadic parameter")
            }
            let type = try resolveType(parameter.type)
            let firstName = parameter.firstName.text
            let internalName = parameter.secondName?.text ?? firstName
            let label: String? = parameter.firstName.tokenKind == .wildcard ? nil : firstName
            if internalName != "_", functionScope.variables[internalName] != nil {
                report(.ambiguous, at: position(of: parameter), item: "invalid redeclaration of '\(internalName)'")
            }
            let variable = Variable(name: internalName, isMutable: false, type: type, owner: function)
            if parameter.type.is(FunctionTypeSyntax.self) {
                nonEscapingParameters.insert(ObjectIdentifier(variable))
            }
            var defaultValue: Expr?
            if let value = parameter.defaultValue?.value, defersDefaults {
                let placeholder = Expr(.nilLiteral, type: type, position: position(of: value))
                pendingParameterDefaults.append(
                    PendingParameterDefault(placeholder: placeholder, value: value, type: type, owner: defaultValueOwner, fieldOwner: fieldDefaultOwner)
                )
                defaultValue = placeholder
            } else if let value = parameter.defaultValue?.value {
                defaultValue = try parameterDefault(value, type: type, owner: defaultValueOwner, isLocalFunction: function.parent != nil)
            }
            function.parameters.append(Parameter(label: label, variable: variable, defaultValue: defaultValue))
            functionScope.variables[internalName] = variable
        }
        if let returnClause {
            function.result = try resolveType(returnClause.type)
        }
    }

    private func parameterDefault(_ value: ExprSyntax, type: TypeRef, owner: TypeRef?, isLocalFunction: Bool) throws -> Expr {
        let start = solver.variableCount
        defer { finishStatement(typeVariablesFrom: start) }
        let resolved = try inTypeScope(of: owner) {
            try coerce(try expression(value, expected: type), to: type, syntax: value)
        }
        if let local = DefaultValueSearch(isLocalFunction: isLocalFunction).variable(in: resolved) {
            throw failure(
                .unsupportedSyntax,
                at: position(of: value),
                item: "default value that uses '\(local.name)'",
                alternative: "pass it as an argument at each call"
            )
        }
        return resolved
    }

    private func resolveParameterDefaults() {
        defer { fieldDefaultOwner = nil }
        for pending in pendingParameterDefaults {
            fieldDefaultOwner = pending.fieldOwner
            let reportedBefore = diagnostics.count
            guard let resolved = try? parameterDefault(pending.value, type: pending.type, owner: pending.owner, isLocalFunction: false) else {
                if diagnostics.count == reportedBefore {
                    report(.unsupportedSyntax, at: pending.placeholder.position, item: "default value \(text(of: pending.value))")
                }
                continue
            }
            pending.placeholder.kind = resolved.kind
            pending.placeholder.type = resolved.type
            resolvedDefaultValues.append(pending.placeholder)
        }
        pendingParameterDefaults = []
    }

    private func rejectDefaultValuesThatContainThemselves() {
        var search = DefaultCycleSearch()
        for value in resolvedDefaultValues {
            rejectDefaultCycles(through: value, usedAt: value.position, &search)
        }
        resolvedDefaultValues = []
    }

    private func rejectDefaultCycles(through value: Expr, usedAt use: Int32, _ search: inout DefaultCycleSearch) {
        let identity = ObjectIdentifier(value)
        guard !search.finished.contains(identity) else { return }
        guard search.open.insert(identity).inserted else {
            if search.reported.insert(identity).inserted {
                report(
                    .unsupportedSyntax,
                    at: use,
                    item: "default value that uses itself",
                    alternative: "pass the argument at the call inside the default value"
                )
            }
            return
        }
        switch value.kind {
        case .defaultArgument(let target):
            rejectDefaultCycles(through: target, usedAt: value.position, &search)
        case .fieldDefault(let field):
            if let target = field.defaultValue {
                rejectDefaultCycles(through: target, usedAt: value.position == 0 ? use : value.position, &search)
            }
        default:
            for child in value.children {
                rejectDefaultCycles(through: child, usedAt: use, &search)
            }
        }
        search.open.remove(identity)
        search.finished.insert(identity)
    }

    private func declareInitializer(_ node: InitializerDeclSyntax, owner: TypeRef, keepsMemberwiseInitializer: Bool = false) {
        let at = position(of: node)
        guard case .structure(let structure) = owner else {
            report(.unsupportedSyntax, at: at, item: "enum initializer")
            return
        }
        if node.optionalMark != nil {
            report(.unsupportedSyntax, at: at, item: "failable initializer")
        }
        rejectUnsupportedModifiers(node.modifiers, allowing: [])
        if node.signature.effectSpecifiers != nil || !node.attributes.isEmpty || node.genericParameterClause != nil {
            report(.unsupportedSyntax, at: at, item: "initializer with effects, attributes or generics")
        }
        if structure.fields.contains(where: \.isStateBox) {
            report(.unsupportedSyntax, at: at, item: "initializer in a view with @State or @Binding")
        }
        let function = FunctionDecl(name: "init", position: at)
        applyAccess(node.modifiers, to: function)
        let functionScope = Scope(parent: mainScope)
        defaultValueOwner = owner
        do {
            try fillSignature(of: function, node.signature.parameterClause, nil, scope: functionScope, defersDefaults: true)
        } catch {}
        defaultValueOwner = nil
        function.result = owner
        prepareSelf(of: function, owner: owner, isMutable: true, scope: functionScope)
        function.isMutating = false
        allFunctions.append(function)
        let table = members[ObjectIdentifier(structure)]
        table?.initializers.append(function)
        if !keepsMemberwiseInitializer {
            table?.hasExplicitInitializer = true
        }

        guard let body = node.body else { return }
        deferredBodies.append(DeferredBody { [unowned self] in
            initializerSelf = function.selfVariable
            resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
            if let selfVariable = initializerSelf {
                InitializationFlow(resolver: self, function: function, structure: structure, selfVariable: selfVariable).run()
            }
            initializerSelf = nil
        })
    }

    private func addMemberwiseInitializer(for structure: StructDecl) {
        guard let table = members[ObjectIdentifier(structure)], !table.hasExplicitInitializer else { return }
        let function = FunctionDecl(name: "init", position: 0)
        for field in structure.fields where field.isMutable || !field.hasDefault {
            let variable = Variable(name: field.name, isMutable: false, type: field.type, owner: function)
            let defaultValue = field.hasDefault ? Expr(.fieldDefault(field), type: field.type, position: 0) : nil
            function.parameters.append(Parameter(label: field.name, variable: variable, defaultValue: defaultValue))
        }
        function.result = .structure(structure)
        table.initializers.append(function)
        table.memberwiseInitializer = function
    }

    private func declareComputedProperty(
        _ binding: PatternBindingSyntax,
        accessors: AccessorBlockSyntax,
        owner: TypeRef,
        modifiers: DeclModifierListSyntax,
        isBuilder: Bool
    ) {
        let at = position(of: binding)
        guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self), let annotation = binding.typeAnnotation?.type else {
            report(.unsupportedSyntax, at: at, item: "computed property without a type annotation")
            return
        }
        let function = FunctionDecl(name: identifier.identifier.text, position: at)
        applyAccess(modifiers, to: function)
        computedAccess[ObjectIdentifier(function)] = accessRank(modifiers)
        rejectRepeatedProperty(function.name, owner: owner, at: at)
        if binding.initializer != nil {
            report(.unsupportedSyntax, at: at, item: "computed property with an initial value")
        }
        let functionScope = Scope(parent: mainScope)
        let isViewBody = isViewHelper(annotation, owner: owner)
        let isBuilderBody = function.name == "body" || isBuilder
        do {
            function.result = isViewBody ? .view : try resolveType(annotation)
        } catch {
            function.result = solver.freshPoison()
        }
        prepareSelf(of: function, owner: owner, isMutable: false, scope: functionScope)
        allFunctions.append(function)
        membersTable(of: owner)?.computed[function.name] = function

        let statements: CodeBlockItemListSyntax
        switch accessors.accessors {
        case .getter(let items):
            statements = items
        case .accessors(let list):
            guard list.count == 1, let getter = list.first, getter.accessorSpecifier.tokenKind == .keyword(.get),
                  let body = getter.body else {
                report(.unsupportedSyntax, at: at, item: "computed property setter or observer")
                return
            }
            if getter.effectSpecifiers != nil || getter.modifier != nil || !getter.attributes.isEmpty {
                report(.unsupportedSyntax, at: at, item: "getter with effects or modifiers")
            }
            statements = body.statements
        }
        deferredBodies.append(DeferredBody { [unowned self] in
            if isViewBody {
                if function.name != "body" { viewHelpers.append(function) }
                resolveViewBody(of: function, statementsOf: statements, scope: functionScope, isBuilder: isBuilderBody)
            } else {
                resolveBody(of: function, statementsOf: statements, scope: functionScope)
            }
        })
    }

    private func rejectRepeatedProperty(_ name: String, owner: TypeRef, at: Int32) {
        if let existing = membersTable(of: owner)?.computed[name], synthesizedRawValues.contains(ObjectIdentifier(existing)) { return }
        let repeatsMethod = membersTable(of: owner)?.methods[name]?.contains { $0.parameters.isEmpty } == true
        if repeatsMethod || hasProperty(name, owner: owner) || clashesWithStateStorage(name, owner: owner) {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
        }
    }

    private func clashesWithStateStorage(_ name: String, owner: TypeRef) -> Bool {
        guard case .structure(let structure) = owner, name.hasPrefix("_") else { return false }
        return structure.fields.contains { $0.isStateBox && $0.name == String(name.dropFirst()) }
    }

    private func hasProperty(_ name: String, owner: TypeRef) -> Bool {
        if case .structure(let structure) = owner, structure.fields.contains(where: { $0.name == name }) {
            return true
        }
        return membersTable(of: owner)?.computed[name] != nil
    }

    private func isViewHelper(_ annotation: TypeSyntax, owner: TypeRef?) -> Bool {
        guard text(of: annotation) == "some View", case .structure(let structure)? = owner else { return false }
        return viewStructs[ObjectIdentifier(structure)] != nil
    }

    func withFunctionContext(_ function: FunctionDecl, scope functionScope: Scope, _ body: () -> Void) {
        let outerScope = scope
        let outerFunction = currentFunction
        let outerJumps = jumps
        scope = Scope(parent: functionScope)
        currentFunction = function
        jumps = []
        defer {
            scope = outerScope
            currentFunction = outerFunction
            jumps = outerJumps
        }
        body()
    }

    func resolveBody(of function: FunctionDecl, statementsOf syntax: CodeBlockItemListSyntax, scope functionScope: Scope) {
        withFunctionContext(function, scope: functionScope) {
            let isInitializer = function.name == "init" && function.selfVariable != nil
            function.body = functionBody(
                syntax,
                result: isInitializer ? .void : function.result,
                position: function.position,
                implicitReturn: !isInitializer
            )
        }
    }

    func functionBody(
        _ syntax: CodeBlockItemListSyntax,
        result: TypeRef,
        position at: Int32,
        implicitReturn: Bool
    ) -> [Stmt] {
        if implicitReturn, syntax.count == 1, let value = singleBranchValue(syntax), isImplicitReturnValue(value, result: result) {
            let start = solver.variableCount
            defer { finishStatement(typeVariablesFrom: start) }
            do {
                if solver.shallow(result) == .void {
                    return [.expression(try expression(value))]
                }
                let converted = try coerce(try expression(value, expected: result), to: result, syntax: value)
                return [.returnValue(converted, position: position(of: value))]
            } catch {
                return []
            }
        }
        let body = statements(syntax, isTopLevel: false)
        if solver.shallow(result) != .void, !solver.isPoisoned(result), !solver.isUnresolved(result), !alwaysExits(body) {
            report(.missingReturn, at: endPosition(of: syntax, fallback: at), item: "missing return in function")
        }
        return body
    }

    private func isImplicitReturnValue(_ value: ExprSyntax, result: TypeRef) -> Bool {
        guard value.is(IfExprSyntax.self) || value.is(SwitchExprSyntax.self) else {
            return syntaxFirstItemIsExpression(value)
        }
        return solver.shallow(result) != .void && isValueForm(value)
    }

    private func syntaxFirstItemIsExpression(_ value: ExprSyntax) -> Bool {
        guard let item = value.parent?.as(CodeBlockItemSyntax.self) else { return false }
        if case .expr = item.item { return true }
        return false
    }

    private func endPosition(of syntax: CodeBlockItemListSyntax, fallback: Int32) -> Int32 {
        guard let parent = syntax.parent else { return fallback }
        var node = Syntax(parent)
        while node.as(CodeBlockSyntax.self) == nil, node.as(AccessorDeclSyntax.self) == nil, let next = node.parent {
            if node.as(ClosureExprSyntax.self) != nil { break }
            node = next
        }
        if let block = node.as(CodeBlockSyntax.self) {
            return position(of: block.rightBrace)
        }
        if let closure = node.as(ClosureExprSyntax.self) {
            return position(of: closure.rightBrace)
        }
        return fallback
    }

}

private struct DefaultCycleSearch {
    var open: Set<ObjectIdentifier> = []
    var finished: Set<ObjectIdentifier> = []
    var reported: Set<ObjectIdentifier> = []
}

private struct DefaultValueSearch {
    let isLocalFunction: Bool

    func declaredVariables(_ statement: Stmt) -> [Variable] {
        switch statement {
        case .declare(let variable, _): [variable]
        case .forArray(let variable, _, let body, _): [variable] + body.flatMap(declaredVariables)
        case .ifElse(_, let then, let otherwise): (then + otherwise).flatMap(declaredVariables)
        default: []
        }
    }

    func counts(_ variable: Variable, ignoring bindings: [Variable]) -> Bool {
        if bindings.contains(where: { $0 === variable }) { return false }
        if isLocalFunction { return true }
        return !variable.isFileScope
    }

    func variable(in value: Expr, ignoring bindings: [Variable] = []) -> Variable? {
        switch value.kind {
        case .variable(let variable), .localCall(let variable, _, _):
            if counts(variable, ignoring: bindings) { return variable }
        case .closure(let function):
            for captured in function.captures where counts(captured, ignoring: bindings) {
                return captured
            }
        case .optionalChain(let base, let binding, let body):
            if let found = variable(in: base, ignoring: bindings) { return found }
            return variable(in: body, ignoring: bindings + [binding])
        case .viewStatements(let body, let result):
            let declared = bindings + [result] + body.flatMap(declaredVariables)
            for expression in body.flatMap(\.expressions) {
                if let found = variable(in: expression, ignoring: declared) { return found }
            }
            return nil
        default:
            break
        }
        for child in value.children {
            if let found = variable(in: child, ignoring: bindings) { return found }
        }
        return nil
    }
}
