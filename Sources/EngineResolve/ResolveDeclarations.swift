import EngineDiagnostics
import EngineIR
import EngineParse
import SwiftSyntax

extension Resolver {
    func collectDeclarations(_ parsedFiles: [ParsedFile]) {
        let fileDeclarations: [[DeclSyntax]] = parsedFiles.map { file in
            file.tree.statements.compactMap { item -> DeclSyntax? in
                if case .decl(let declaration) = item.item { return declaration }
                return nil
            }
        }
        var declaredTypes: Set<String> = []
        for declarations in fileDeclarations {
            collectTypeNames(declarations, into: &declaredTypes)
        }
        for (index, file) in parsedFiles.enumerated() {
            withFileContext(index) {
                rejectDeclarationsNamedLikeLibraryTypes(file.tree)
            }
        }
        declaredTypeNames = declaredTypes
        for (index, declarations) in fileDeclarations.enumerated() {
            withFileContext(index) {
                collectProgramProtocols(declarations, declaredTypes: declaredTypes)
            }
        }
        for (index, declarations) in fileDeclarations.enumerated() {
            withFileContext(index) {
                collectExtensionConformances(declarations)
            }
        }
        for (index, declarations) in fileDeclarations.enumerated() {
            withFileContext(index) {
                declareNominalNames(declarations, outer: nil, declaredTypes: declaredTypes)
            }
        }
        for (index, file) in parsedFiles.enumerated() {
            withFileContext(index) {
                specializeGenericTypeUses(file.tree)
            }
        }
        resolveNominalShapes()
        shareClassStorage()
        rejectInfiniteLayouts()
        declareProgramProtocols(fileDeclarations)
        for (index, declarations) in fileDeclarations.enumerated() {
            withFileContext(index) {
                declareFunctionSignatures(declarations)
            }
        }
        prepareOrderings()
        var topNames: Set<String> = []
        for (index, file) in parsedFiles.enumerated() {
            withFileContext(index) {
                topNames.formUnion(variableNames(in: file.tree))
            }
        }
        topLevelVariableNames = topNames
        resolveStaticInitializers()
        resolveParameterDefaults()
        resolveFieldDefaults()
        finishProgramProtocols()
        rejectDefaultValuesThatContainThemselves()
        checkBindableFields()
        rejectUnobservedClassesInViews()
        checkViewConformances()
        checkCustomStyleStructs()
        checkViewModifierStructs()
        checkViewExtensionNames()
        checkIdentifiableConformances()
        checkEnumConformances()
        checkEquatableConformances()
        checkCodableConformances()
        checkGenericSendableArguments()
        checkFocusStateTypes()
    }

    private func collectTypeNames(_ declarations: [DeclSyntax], into names: inout Set<String>) {
        for declaration in declarations {
            guard let block = memberBlock(of: declaration) else { continue }
            if let name = declaration.as(StructDeclSyntax.self)?.name.text ?? declaration.as(EnumDeclSyntax.self)?.name.text
                ?? declaration.as(ClassDeclSyntax.self)?.name.text {
                names.insert(name)
            }
            collectTypeNames(nestedTypeDeclarations(in: block), into: &names)
        }
    }

    private func declareNominalNames(_ declarations: [DeclSyntax], outer: TypeRef?, declaredTypes: Set<String>) {
        for declaration in declarations {
            if outer == nil, recordGenericTypeDeclaration(declaration) {
                continue
            }
            let simpleName = declaration.as(StructDeclSyntax.self)?.name.text ?? declaration.as(EnumDeclSyntax.self)?.name.text
                ?? declaration.as(ClassDeclSyntax.self)?.name.text ?? ""
            declareNominal(declaration, named: simpleName, outer: outer, declaredTypes: declaredTypes, generics: true)
        }
    }

    @discardableResult
    func declareNominal(_ declaration: DeclSyntax, named simpleName: String, registeredAs registeredName: String? = nil, outer: TypeRef?, declaredTypes: Set<String>, generics checksGenerics: Bool) -> TypeRef? {
        let registeredName = registeredName ?? simpleName
        var declared: TypeRef?
        let extensions = checksGenerics && registeredName == simpleName ? takeExtensionConformances(of: qualifiedTypeName(simpleName, in: outer)) : []
        if let node = declaration.as(StructDeclSyntax.self) {
            var conformances = declaredConformances(node.inheritanceClause, extensions: extensions, declaredTypes: declaredTypes, isEnum: false)
            let conformsToView = conformances.view
            let conformsToIdentifiable = conformances.identifiable
            rejectUnsupportedModifiers(node.modifiers, allowing: [])
            let erasedParameters = conformsToView && checksGenerics ? erasableViewParameters(node) : nil
            if erasedParameters == nil {
                rejectNominalFeatures(checksGenerics ? node.genericParameterClause : nil, node.genericWhereClause, node.attributes, position(of: node), isView: conformsToView)
            } else {
                rejectNominalFeatures(nil, nil, node.attributes, position(of: node), isView: true)
            }
            reportUnsupportedConformances(conformances, at: position(of: node))
            let isFilePrivateTopLevel = outer == nil && (hasModifier("private", node.modifiers) || hasModifier("fileprivate", node.modifiers))
            rejectDuplicateType(registeredName, in: outer, isFilePrivate: isFilePrivateTopLevel, at: position(of: node))
            if conformances.comparable, !checksGenerics || node.genericParameterClause != nil {
                report(.unsupportedSyntax, at: position(of: node), item: "Comparable on a generic type", alternative: "declare a Comparable struct for each type it holds, or sort with sorted(by:) and a closure")
            }
            if conformances.encodable, !checksGenerics || node.genericParameterClause != nil {
                reportOnce(.unsupportedSyntax, at: conformances.encodablePosition ?? position(of: node), item: "Encodable or Codable on a generic type", alternative: "declare Decodable on the generic type, or declare an Encodable struct for each type it holds")
                conformances.encodable = false
            }
            let structure = StructDecl(name: qualifiedTypeName(simpleName, in: outer))
            if let erasedParameters {
                erasedViewParameters[ObjectIdentifier(structure)] = erasedParameters
            }
            declared = .structure(structure)
            allStructs.append(structure)
            if conformsToView {
                viewStructs[ObjectIdentifier(structure)] = conformances.position(of: "View") ?? position(of: node)
            }
            if conformances.viewModifier {
                viewModifierStructs[ObjectIdentifier(structure)] = conformances.position(of: "ViewModifier") ?? position(of: node)
            }
            if conformances.shape, let generics = node.genericParameterClause {
                report(.unsupportedSyntax, at: position(of: generics), item: "generic Shape struct \(simpleName)", alternative: "declare the shape without generic parameters, with stored values of concrete types")
            } else if conformances.shape {
                shapeStructs[ObjectIdentifier(structure)] = conformances.position(of: "Shape") ?? position(of: node)
            }
            if let style = conformances.style {
                customStyleStructs[ObjectIdentifier(structure)] = style
                customStylePositions[ObjectIdentifier(structure)] = conformances.position(of: style.rawValue) ?? position(of: node)
            }
            if conformsToIdentifiable {
                identifiableStructs[ObjectIdentifier(structure)] = conformances.position(of: "Identifiable") ?? position(of: node)
                identifiableAccess[ObjectIdentifier(structure)] = topLevelAccessRank(node.modifiers)
            }
            members[ObjectIdentifier(structure)] = NominalMembers()
            registerStructConformances(conformances, of: structure, at: position(of: node))
            registerProgramConformances(conformances, of: .structure(structure), checksGenerics: checksGenerics, at: position(of: node))
        } else if let node = declaration.as(ClassDeclSyntax.self), outer == nil {
            let structure = declareClass(node, extensions: extensions, declaredTypes: declaredTypes)
            let isFilePrivateTopLevel = hasModifier("private", node.modifiers) || hasModifier("fileprivate", node.modifiers)
            rejectDuplicateType(node.name.text, in: outer, isFilePrivate: isFilePrivateTopLevel, at: position(of: node))
            declared = .structure(structure)
            allStructs.append(structure)
            members[ObjectIdentifier(structure)] = NominalMembers()
        } else if let node = declaration.as(EnumDeclSyntax.self) {
            let conformances = declaredConformances(node.inheritanceClause, extensions: extensions, declaredTypes: declaredTypes, isEnum: true)
            rejectUnsupportedModifiers(node.modifiers, allowing: [])
            rejectNominalFeatures(checksGenerics ? node.genericParameterClause : nil, node.genericWhereClause, node.attributes, position(of: node), isView: false)
            reportUnsupportedConformances(conformances, at: position(of: node))
            let isFilePrivateTopLevel = outer == nil && (hasModifier("private", node.modifiers) || hasModifier("fileprivate", node.modifiers))
            rejectDuplicateType(registeredName, in: outer, isFilePrivate: isFilePrivateTopLevel, at: position(of: node))
            let enumeration = EnumDecl(name: qualifiedTypeName(simpleName, in: outer))
            declared = .enumeration(enumeration)
            allEnums.append(enumeration)
            members[ObjectIdentifier(enumeration)] = NominalMembers()
            registerEnumConformances(conformances, of: enumeration, modifiers: node.modifiers, at: position(of: node))
            registerProgramConformances(conformances, of: .enumeration(enumeration), checksGenerics: checksGenerics, at: position(of: node))
        }
        guard let declared, let identity = nominalIdentity(declared), let block = memberBlock(of: declaration) else { return nil }
        let modifiers = declaration.asProtocol(WithModifiersSyntax.self)?.modifiers
        let isPrivate = modifiers.map { hasModifier("private", $0) } == true
        let isFilePrivate = isPrivate || modifiers.map { hasModifier("fileprivate", $0) } == true
        register(declared, named: registeredName, in: outer, private: isPrivate, filePrivate: isFilePrivate)
        typeFile[identity] = currentFileIndex
        if modifiers.map(isPublicAccess) == true {
            publicNominals.insert(identity)
        }
        nominalDeclarations[identity] = declaration
        nominalTypesBySyntax[declaration.id] = declared
        nominals.append(NominalSyntax(node: declaration, type: declared, name: simpleName))
        declareNominalNames(nestedTypeDeclarations(in: block), outer: declared, declaredTypes: declaredTypes)
        return declared
    }

    private func qualifiedTypeName(_ name: String, in outer: TypeRef?) -> String {
        guard let outer else { return name }
        return "\(typeName(of: outer)).\(name)"
    }

    private func register(_ type: TypeRef, named name: String, in outer: TypeRef?, private isPrivate: Bool, filePrivate isFilePrivate: Bool) {
        guard let identity = nominalIdentity(type) else { return }
        guard let outer, let outerIdentity = nominalIdentity(outer) else {
            if isFilePrivate, files.count > 1 {
                privateTypesByFile[currentFileIndex, default: [:]][name] = type
                return
            }
            switch type {
            case .structure(let structure): structs[name] = structure
            case .enumeration(let enumeration): enums[name] = enumeration
            default: break
            }
            return
        }
        nestedTypes[outerIdentity, default: [:]][name] = type
        outerTypes[identity] = outer
        if isPrivate {
            privateNestedTypes.insert(identity)
        }
    }

    func isViewBuilderAttribute(_ attributes: AttributeListSyntax) -> Bool {
        attributes.count == 1 && text(of: attributes) == "@ViewBuilder"
    }

    private func isErasedContentProperty(_ node: VariableDeclSyntax, in structure: StructDecl) -> Bool {
        guard isViewBuilderAttribute(node.attributes), isErasedViewStruct(structure), node.bindings.count == 1,
              let binding = node.bindings.first, binding.accessorBlock == nil, binding.initializer == nil,
              let annotation = binding.typeAnnotation?.type, annotation.is(FunctionTypeSyntax.self) else { return false }
        let isContent = withDeclarationContext(.structure(structure)) { (try? resolveType(annotation)).flatMap(erasedForm)?.parameters != nil }
        if isContent, let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text {
            viewBuilderFields[ObjectIdentifier(structure), default: []].insert(name)
        }
        return isContent
    }

    private func isViewBuilderHelper(_ node: VariableDeclSyntax, in structure: StructDecl) -> Bool {
        guard isViewBuilderAttribute(node.attributes), viewStructs[ObjectIdentifier(structure)] != nil,
              node.bindings.count == 1, let binding = node.bindings.first, binding.accessorBlock != nil,
              let annotation = binding.typeAnnotation?.type else {
            return false
        }
        return text(of: annotation) == "some View"
    }

    private func rejectDuplicateType(_ name: String, in outer: TypeRef?, isFilePrivate: Bool = false, at position: Int32) {
        if let outer {
            if nestedType(name, in: outer) != nil {
                report(.ambiguous, at: position, item: "invalid redeclaration of '\(name)'")
            }
            return
        }
        if files.count > 1 {
            if privateTypesByFile[currentFileIndex]?[name] != nil {
                report(.ambiguous, at: position, item: "invalid redeclaration of '\(name)'")
                return
            }
            let sharedIdentity: ObjectIdentifier? = structs[name].map(ObjectIdentifier.init) ?? enums[name].map(ObjectIdentifier.init)
            if let sharedIdentity, !isFilePrivate || typeFile[sharedIdentity] == currentFileIndex {
                report(.ambiguous, at: position, item: "invalid redeclaration of '\(name)'")
            }
            return
        }
        if structs[name] != nil || enums[name] != nil {
            report(.ambiguous, at: position, item: "invalid redeclaration of '\(name)'")
        }
    }

    private func rejectNominalFeatures(
        _ generics: GenericParameterClauseSyntax?,
        _ whereClause: GenericWhereClauseSyntax?,
        _ attributes: AttributeListSyntax,
        _ position: Int32,
        isView: Bool
    ) {
        if let generics, let viewParameter = generics.parameters.first(where: { $0.inheritedType.map { text(of: $0) } == "View" }) {
            report(
                .unsupportedSyntax,
                at: position,
                item: isView ? "generic view struct with a where clause or a type parameter constraint the engine does not support beside \(viewParameter.name.text): View" : "generic type over \(viewParameter.name.text): View that is not itself a View",
                alternative: isView ? erasedViewAlternative : "declare it as a View, as in struct Card<Content: View>: View, or wrap the content with a ViewModifier"
            )
        } else if generics != nil {
            report(.unsupportedSyntax, at: position, item: "generic type declaration", alternative: "declare a type for each use with concrete types, as in enum StoriesState { case loading, loaded([Story]), failed(String) }")
        }
        if let whereClause {
            report(.unsupportedSyntax, at: position, item: "where clause \(text(of: whereClause))")
        }
        if !attributes.isEmpty {
            report(.unsupportedSyntax, at: position, item: "attribute \(text(of: attributes))")
        }
    }

    private func resolveNominalShapes() {
        for nominal in nominals {
            withFileContext(fileIndex(of: nominal.node)) {
                shapeNominal(nominal.node, as: nominal.type)
            }
        }
    }

    func shapeNominal(_ declaration: DeclSyntax, as type: TypeRef) {
        guard let identity = nominalIdentity(type), shapedNominals.insert(identity).inserted, let block = memberBlock(of: declaration) else { return }
        withDeclarationContext(type) {
            switch type {
            case .structure(let structure):
                for member in block.members {
                    resolveStoredProperty(member.decl, in: structure)
                }
            case .enumeration(let enumeration):
                var elements: [(EnumCaseElementSyntax, EnumCaseDecl)] = []
                for member in block.members {
                    elements += resolveEnumCases(member.decl, in: enumeration)
                }
                synthesizeRawValues(of: enumeration, from: elements)
                synthesizeCaseFunctions(of: enumeration)
            default:
                break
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
        if isAppStorageDeclaration(node) {
            resolveAppStorageProperty(node, in: structure)
            return
        }
        if isEnvironmentDeclaration(node) {
            resolveEnvironmentProperty(node, in: structure)
            return
        }
        let isBindable = isBindableAttribute(node.attributes) && viewStructs[ObjectIdentifier(structure)] != nil
        if !node.attributes.isEmpty, !isBindable, !isViewBuilderHelper(node, in: structure), !isErasedContentProperty(node, in: structure) {
            let attribute = text(of: node.attributes)
            let alternative = structure.isClass ? observableAlternative : pendingPropertyWrapperAlternatives[propertyWrapperName(attribute)]
            report(.unsupportedSyntax, at: position(of: node), item: "attribute \(attribute)", alternative: alternative)
        }
        for binding in node.bindings where binding.accessorBlock == nil || declaresStoredObservers(binding) {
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
                field.isBindable = isBindable
                fieldPositions[ObjectIdentifier(field)] = position(of: binding)
                fieldFile[ObjectIdentifier(field)] = currentFileIndex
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

    private func poisonIfUnresolved(_ type: TypeRef) {
        var stored = type
        if case .stateBox(let value) = stored { stored = value }
        if case .variable = solver.shallow(stored) {
            _ = solver.unify(stored, solver.freshPoison())
        }
    }

    private func isOptionalType(_ type: TypeRef) -> Bool {
        if case .optional = type { return true }
        return false
    }

    func resolveFieldDefaults() {
        resolveFieldDefaults(pendingFieldDefaults, refillsSpeculationBudget: true)
        pendingFieldDefaults = []
    }

    func resolveFieldDefaults(_ list: [PendingFieldDefault], refillsSpeculationBudget: Bool = false) {
        let outerScope = scope
        defer {
            fieldDefaultOwner = nil
            defaultValuePosition = nil
            scope = outerScope
        }
        for pending in list {
            withFileContext(fileIndex(of: pending.value)) {
            if postponesFieldDefaultsReadingGlobals, pending.field.storedSettingKey == nil, readsTopLevelVariable(pending.value),
               pending.isAnnotated || (!pending.field.isStateBox && viewStructs[ObjectIdentifier(pending.owner)] == nil && readsGlobalOutsideItsType(pending)) {
                if pending.isAnnotated || inferTypeOfGlobalDefault(pending) {
                    lateFieldDefaults.append(pending)
                }
                return
            }
            if refillsSpeculationBudget {
                speculationBudget = maximumSpeculationsPerUnit
            }
            fieldDefaultOwner = pending.owner
            defaultValuePosition = position(of: pending.value)
            scope = Scope(parent: memberScopeParent(of: .structure(pending.owner)))
            scope.staticOwner = .structure(pending.owner)
            let start = solver.variableCount
            var storedSettingDefault: Expr?
            do {
                var type = pending.field.type
                if case .stateBox(let value) = type { type = value }
                let value = try timerFieldDefault(pending) ?? initialValue(pending.value, of: pending.field.name, declared: type, isAnnotated: pending.isAnnotated)
                if pending.field.storedSettingKey != nil {
                    storedSettingDefault = value
                } else {
                    pending.field.defaultValue = pending.field.isStateBox
                        ? stateSlot(pending.field, in: pending.owner, defaultValue: value)
                        : value
                }
                resolvedDefaultValues.append(value)
                defaultValueRoots.append(value)
                fieldDefaultRoots.append(value)
                if pending.field.isStateBox {
                    deferredChecks.append(.inferred(type, item: pending.field.name, position: position(of: pending.value)))
                }
            } catch {
                deferredChecks.removeAll()
                poisonIfUnresolved(pending.field.type)
            }
            finishStatement(typeVariablesFrom: start)
            if let storedSettingDefault {
                finishStoredSetting(pending.field, defaultValue: storedSettingDefault, syntax: pending.value)
            }
            }
        }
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

    private func rejectInfiniteLayouts() {
        for nominal in nominals {
            let type = nominal.type
            var visited: Set<TypeRef> = []
            if storedTypes(of: type).contains(where: { containsByValue(type, in: $0, visited: &visited) }) {
                report(.unsupportedType, at: position(of: nominal.node), item: "'\(typeName(of: type))' contains itself by value")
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
        if isClassType(type) { return false }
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
            } else if let node = declaration.as(ExtensionDeclSyntax.self) {
                declareExtension(node)
            } else if let specializations = specializationsBySyntax[declaration.id] {
                for type in specializations {
                    declareNominalMembers(declaration, as: type)
                }
            } else {
                declareNominalMembers(declaration)
            }
        }
    }

    private func declareNominalMembers(_ declaration: DeclSyntax) {
        guard let type = nominalTypesBySyntax[declaration.id] else { return }
        declareNominalMembers(declaration, as: type)
    }

    func declareNominalMembers(_ declaration: DeclSyntax, as type: TypeRef) {
        guard let block = memberBlock(of: declaration) else { return }
        withDeclarationContext(type) {
            declareMembers(block, owner: type)
            if case .structure(let structure) = type, structure.isClass {
                addDefaultClassInitializer(for: structure, at: position(of: declaration))
            } else if case .structure(let structure) = type {
                addMemberwiseInitializer(for: structure)
            }
        }
        for nested in nestedTypeDeclarations(in: block) {
            guard let name = nominalName(of: nested), let nestedType = nestedType(name, in: type) else { continue }
            declareNominalMembers(nested, as: nestedType)
        }
    }

    private func declareExtension(_ node: ExtensionDeclSyntax) {
        let at = position(of: node)
        if let styleOwner = registerStyleShortcuts(node) {
            if styleOwner != .void {
                withDeclarationContext(styleOwner) {
                    declareMembers(node.memberBlock, owner: styleOwner, isExtension: true)
                }
            }
            return
        }
        if let member = node.extendedType.as(MemberTypeSyntax.self) {
            guard let owner = try? resolveType(TypeSyntax(member)), nominalIdentity(owner) != nil else {
                report(.unsupportedSyntax, at: at, item: "extension of \(text(of: node.extendedType))")
                return
            }
            declareExtensionMembers(node, owner: owner)
            return
        }
        guard let extended = node.extendedType.as(IdentifierTypeSyntax.self), extended.genericArgumentClause == nil else {
            report(.unsupportedSyntax, at: at, item: "extension of \(text(of: node.extendedType))")
            return
        }
        let name = extended.name.text
        if programProtocols[name] != nil {
            return
        }
        if genericDeclarations[name] != nil {
            report(.unsupportedSyntax, at: at, item: "extension of the generic type \(name)", alternative: "declare the members inside \(name) itself")
            return
        }
        if name == "View", importsSwiftUI, structNamed(name) == nil {
            declareViewExtension(node)
            return
        }
        let owner: TypeRef
        if let found = nominalType(named: name) {
            owner = found
        } else if let library = extendableLibraryType(named: name) {
            declareLibraryExtension(node, owner: library, name: name)
            return
        } else if libraryProtocolNames.contains(name) || (importsSwiftUI && swiftUIProtocolNames.contains(name)) {
            report(.unsupportedSyntax, at: at, item: "extension of the protocol \(name)", alternative: "write a free function, or the method in each type that needs it")
            return
        } else if name == "Array" || name == "Optional" || name == "Dictionary" || name == "Set" {
            report(.unsupportedSyntax, at: at, item: "extension of the generic type \(name)", alternative: "write a free function that takes the value, as in func total(of values: [Int]) -> Int")
            return
        } else if knownUnsupportedTypes.contains(name) || ["Int", "Double", "Bool", "String", "Array", "Optional"].contains(name)
                    || (importsSwiftUI && (swiftUIViewNames.contains(name) || firstClassValueTypes.contains(name) || name == "View"))
                    || isCapabilityViewName(name) {
            report(.unsupportedSyntax, at: at, item: "extension of \(name)", alternative: "extend a type the program declares, or write a function")
            return
        } else {
            report(.unknownName, at: position(of: extended), item: name)
            return
        }
        declareExtensionMembers(node, owner: owner)
    }

    private func declareViewExtension(_ node: ExtensionDeclSyntax) {
        let at = position(of: node)
        if !node.modifiers.isEmpty || node.inheritanceClause != nil || node.genericWhereClause != nil || !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "extension of View with modifiers, a conformance, a where clause or attributes", alternative: viewModifierAlternative)
        }
        for member in node.memberBlock.members {
            guard let function = member.decl.as(FunctionDeclSyntax.self), !isStatic(function.modifiers),
                  function.signature.returnClause.map({ text(of: $0.type) == "some View" }) == true else {
                report(.unsupportedSyntax, at: position(of: member), item: "this member of an extension of View", alternative: "declare methods that return some View, as in func card() -> some View { modifier(Card()) }")
                continue
            }
            declareViewExtensionMethod(function)
        }
    }

    private func declareViewExtensionMethod(_ node: FunctionDeclSyntax) {
        let at = position(of: node)
        let function = FunctionDecl(name: node.name.text, position: at)
        rejectUnsupportedModifiers(node.modifiers, allowing: [])
        function.isPublic = isPublicAccess(node.modifiers)
        let isBuilder = isViewBuilderAttribute(node.attributes)
        let erased = erasableViewFunctionParameters(node)
        rejectFunctionFeatures(node, at: at, allowsViewBuilder: isBuilder, isSpecialized: erased != nil)
        declareAsyncEffects(node, of: function, owner: nil, at: at)
        allFunctions.append(function)
        functionFile[ObjectIdentifier(function)] = currentFileIndex
        let functionScope = Scope(parent: currentFileScope)
        do {
            try withFunctionSubstitutions(erased) {
                try fillSignature(of: function, node.signature.parameterClause, nil, scope: functionScope, defersDefaults: true, inoutPolicy: .rejected("inout parameter of a view builder function"))
            }
            recordErasedCallee(function, infers: erasedThunks(of: erased))
            function.result = .view
        } catch {
            function.result = solver.freshPoison()
        }
        let selfVariable = Variable(name: "self", isMutable: false, type: .view, owner: function)
        function.selfVariable = selfVariable
        functionScope.variables["self"] = selfVariable
        receivedViewVariables.append((selfVariable, "self in the View method \(function.name)"))
        viewExtensionMethods[function.name, default: []].append(function)
        guard let body = node.body else {
            report(.unsupportedSyntax, at: at, item: "function without a body")
            return
        }
        enqueueDeferredBody { [unowned self] in
            let outerSelf = viewExtensionSelf
            viewExtensionSelf = selfVariable
            defer { viewExtensionSelf = outerSelf }
            viewHelpers.append(function)
            withFunctionSubstitutions(erased) {
                resolveViewBody(of: function, statementsOf: body.statements, scope: functionScope, isBuilder: isBuilder)
            }
        }
    }

    private func declareExtensionMembers(_ node: ExtensionDeclSyntax, owner: TypeRef) {
        let at = position(of: node)
        if let modifier = node.modifiers.first {
            report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))' on an extension", alternative: "put the access level on each member")
        }
        if let inheritance = node.inheritanceClause, !mergedExtensionConformances.contains(node.id) {
            report(.unsupportedSyntax, at: at, item: "conformance \(text(of: inheritance)) in an extension", alternative: "declare the conformance on the type itself")
        }
        if let whereClause = node.genericWhereClause {
            let extended: StructDecl? = if case .structure(let structure) = owner { structure } else { nil }
            if !(extended.map { isEmptyViewSpecialization(whereClause, of: $0, members: node.memberBlock) } ?? false) {
                let alternative = extended.map(isErasedViewStruct) == true ? "write only where Content == EmptyView, with initializers only" : nil
                report(.unsupportedSyntax, at: at, item: "where clause \(text(of: whereClause))", alternative: alternative)
            }
        }
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))")
        }
        let outerSpecialization = declaringEmptyViewSpecialization
        if case .structure(let structure) = owner, let whereClause = node.genericWhereClause {
            declaringEmptyViewSpecialization = emptyViewSpecializedThunk(whereClause, of: structure, members: node.memberBlock)
        }
        defer { declaringEmptyViewSpecialization = outerSpecialization }
        withDeclarationContext(owner) {
            declareMembers(node.memberBlock, owner: owner, isExtension: true)
        }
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
                declareProperties(node, owner: owner, inExtension: isExtension)
            case .enumCaseDecl:
                if case .structure = owner {
                    report(.unsupportedSyntax, at: position(of: member), item: "enum case in a struct")
                } else if isExtension {
                    report(.typeMismatch, at: position(of: member), item: "enum case in an extension")
                }
            case .structDecl, .enumDecl:
                if isExtension {
                    report(.unsupportedSyntax, at: position(of: member), item: "type declared in an extension", alternative: "declare it inside the type itself")
                }
            default:
                report(
                    .unsupportedSyntax,
                    at: position(of: member),
                    item: "\(memberDeclarationKind(member.decl)) declared inside \(typeName(of: owner))",
                    alternative: "declare a struct, enum, property, method or initializer"
                )
            }
        }
    }

    private func memberDeclarationKind(_ declaration: DeclSyntax) -> String {
        switch declaration.as(DeclSyntaxEnum.self) {
        case .classDecl: "class"
        case .actorDecl: "actor"
        case .protocolDecl: "protocol"
        case .typeAliasDecl: "typealias"
        case .associatedTypeDecl: "associatedtype"
        case .subscriptDecl: "subscript"
        case .deinitializerDecl: "deinit"
        case .extensionDecl: "extension"
        case .ifConfigDecl: "#if block"
        case .macroExpansionDecl: "macro expansion"
        case .operatorDecl: "operator"
        case .precedenceGroupDecl: "precedence group"
        default: "declaration"
        }
    }

    func rejectUnsupportedModifiers(_ modifiers: DeclModifierListSyntax, allowing allowed: Set<String>) {
        let accessLevels: Set<String> = ["private", "fileprivate", "internal", "public"]
        for modifier in modifiers {
            let name = modifier.name.text
            if (!allowed.contains(name) && !accessLevels.contains(name)) || modifier.detail != nil {
                report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))'", alternative: name == "nonisolated" ? concurrencyAlternative : classModifierAlternatives[name])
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

    func hasModifier(_ name: String, _ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == name }
    }

    private func applyAccess(_ modifiers: DeclModifierListSyntax, to function: FunctionDecl) {
        function.isPrivate = hasModifier("private", modifiers)
        function.isBelowInternalAccess = function.isPrivate || hasModifier("fileprivate", modifiers)
        function.isPublic = isPublicAccess(modifiers)
        functionFile[ObjectIdentifier(function)] = currentFileIndex
    }

    func declareProperties(_ node: VariableDeclSyntax, owner: TypeRef, inExtension: Bool = false) {
        var isEnum = false
        if case .enumeration = owner { isEnum = true }
        if isEnum {
            rejectUnsupportedModifiers(node.modifiers, allowing: [])
            if !node.attributes.isEmpty {
                report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
            }
        }
        let computed = Array(node.bindings).filter { $0.accessorBlock != nil && observerAccessors($0.accessorBlock) == nil }
        if node.bindings.count > 1, node.bindings.contains(where: { $0.accessorBlock != nil }) {
            report(.unsupportedSyntax, at: position(of: node), item: "'var' declarations with multiple variables cannot have explicit getters, setters or observers", alternative: "declare each property on its own line")
            return
        }
        if !computed.isEmpty, node.bindingSpecifier.tokenKind != .keyword(.var) {
            report(.unsupportedSyntax, at: position(of: node), item: "computed property declared with let", alternative: "use var")
        }
        for binding in node.bindings {
            if let observers = observerAccessors(binding.accessorBlock) {
                declareObservers(node, binding, accessors: observers, owner: owner, inExtension: inExtension)
            } else if let accessors = binding.accessorBlock {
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

    func isMutating(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == "mutating" }
    }

    @discardableResult
    func declareFunction(_ node: FunctionDeclSyntax, owner: TypeRef?, isStatic: Bool = false, substitutions specialized: [String: TypeRef]? = nil) -> FunctionDecl? {
        let at = position(of: node)
        let erased = specialized == nil && !isStatic ? erasableViewFunctionParameters(node) : nil
        if node.genericParameterClause != nil, specialized == nil, erased == nil {
            recordGenericFunction(node, owner: owner, isStatic: isStatic)
            return nil
        }
        let registers = specialized == nil
        let substitutions = specialized ?? erased
        if registers {
            rejectMethodBesideGenericMethod(node.name.text, owner: owner, at: at)
        }
        let function = FunctionDecl(name: node.name.text, position: at)
        function.parent = nil
        rejectUnsupportedOperator(node, owner: owner, isStatic: isStatic)
        rejectUnsupportedModifiers(node.modifiers, allowing: owner == nil ? [] : (isStatic ? ["static"] : ["mutating"]))
        let returnsView = node.signature.returnClause.map { isViewHelper($0.type, owner: owner) } == true
        if isStatic, returnsView {
            report(.unsupportedSyntax, at: at, item: "static function that returns a view", alternative: "use a view struct")
        }
        let isBuilder = returnsView && isViewBuilderAttribute(node.attributes)
        rejectFunctionFeatures(node, at: at, allowsViewBuilder: isBuilder, isSpecialized: !registers || erased != nil)
        declareAsyncEffects(node, of: function, owner: owner, at: at)
        if returnsView, isMutating(node.modifiers) {
            report(.unsupportedSyntax, at: at, item: "mutating method that returns a view")
        }
        applyAccess(node.modifiers, to: function)
        if isMutating(node.modifiers), case .structure(let structure)? = owner, structure.fields.contains(where: \.isStateBox) {
            report(.unsupportedSyntax, at: at, item: "mutating method in a view with @State")
        }
        if isMutating(node.modifiers), case .structure(let structure)? = owner, structure.isClass {
            report(.typeMismatch, at: at, item: "'mutating' is not valid on instance methods in classes", alternative: "leave it out; a class method can change the object's properties")
        }
        allFunctions.append(function)

        let functionScope = Scope(parent: memberScopeParent(of: owner))
        let outerFieldDefaultOwner = fieldDefaultOwner
        let outerDefaultValueOwner = defaultValueOwner
        if case .structure(let structure)? = owner {
            fieldDefaultOwner = structure
        }
        defaultValueOwner = owner
        defer {
            fieldDefaultOwner = registers ? nil : outerFieldDefaultOwner
            defaultValueOwner = registers ? nil : outerDefaultValueOwner
        }
        do {
            try withFunctionSubstitutions(substitutions) {
                try fillSignature(
                    of: function,
                    node.signature.parameterClause,
                    returnsView ? nil : node.signature.returnClause,
                    scope: functionScope,
                    defersDefaults: true,
                    substitutions: substitutions,
                    inoutPolicy: inoutParameterPolicy(node, owner: owner, isStatic: isStatic, returnsView: returnsView, isSpecialized: specialized != nil, isAsync: function.isAsync)
                )
            }
            recordErasedCallee(function, infers: erasedThunks(of: erased))
            if returnsView { function.result = .view }
        } catch {
            function.result = solver.freshPoison()
        }

        if !registers, let owner {
            prepareSelf(of: function, owner: owner, isMutable: isMutating(node.modifiers), scope: functionScope)
        } else if isStatic, let owner {
            functionScope.staticOwner = owner
            staticFunctionOwners[ObjectIdentifier(function)] = owner
            let clashesWithProperty = function.parameters.isEmpty && membersTable(of: owner)?.staticProperties[function.name] != nil
            if clashesWithProperty || isEnumCase(function.name, of: owner) {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(function.name)'")
            }
            rejectDuplicateSignature(of: function, owner: owner, isStatic: true)
            rejectOperatorOnACapabilityType(node.name, owner: owner, at: at)
            membersTable(of: owner)?.staticMethods[function.name, default: []].append(function)
        } else {
            rejectDuplicateSignature(of: function, owner: owner)
        }
        if isStatic || !registers {
        } else if let owner {
            if function.parameters.isEmpty, hasProperty(function.name, owner: owner) || clashesWithStateStorage(function.name, owner: owner) {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(function.name)'")
            }
            prepareSelf(of: function, owner: owner, isMutable: isMutating(node.modifiers), scope: functionScope)
            membersTable(of: owner)?.methods[function.name, default: []].append(function)
        } else if registers {
            if function.isBelowInternalAccess, files.count > 1 {
                privateTopLevelFunctionsByFile[currentFileIndex, default: [:]][function.name, default: []].append(function)
            } else {
                globalFunctions[function.name, default: []].append(function)
            }
        }

        guard let body = node.body else {
            report(.unsupportedSyntax, at: at, item: "function without a body")
            return function
        }
        enqueueDeferredBody { [unowned self] in
            withFunctionSubstitutions(substitutions) {
                if returnsView {
                    viewHelpers.append(function)
                    resolveViewBody(of: function, statementsOf: body.statements, scope: functionScope, isBuilder: isBuilder || isBuilderRequirement(node, owner: owner))
                } else {
                    resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
                }
            }
        }
        return function
    }

    private func rejectUnsupportedOperator(_ node: FunctionDeclSyntax, owner: TypeRef?, isStatic: Bool) {
        guard case .binaryOperator(let name) = node.name.tokenKind else { return }
        if owner == nil {
            report(.unsupportedSyntax, at: position(of: node.name), item: "operator \(name) declared at the top level", alternative: "declare it as a static func inside the type it compares")
        } else if !isStatic || (name != "==" && name != "!=" && !(name == "<" && owner.map(isDeclaredComparable) == true)) {
            report(.unsupportedSyntax, at: position(of: node.name), item: "operator \(name) declared in a type", alternative: "declare static func == or !=, static func < in a Comparable type, or a method with a name")
        } else if node.signature.effectSpecifiers != nil {
            report(.unsupportedSyntax, at: position(of: node.name), item: "throwing or async operator \(name)", alternative: "declare static func \(name) without throws or async, as Equatable and Comparable require")
        } else if node.modifiers.contains(where: { $0.name.tokenKind == .keyword(.private) || $0.name.tokenKind == .keyword(.fileprivate) }) {
            report(.unsupportedSyntax, at: position(of: node.name), item: "private operator \(name)", alternative: "remove private, so the operator is used wherever the type is compared")
        } else if name != "<", case .enumeration(let enumeration)? = owner, enumeration.cases.allSatisfy(\.payload.isEmpty) {
            report(.unsupportedSyntax, at: position(of: node.name), item: "operator \(name) declared in an enum without payloads", alternative: "remove it, since the cases already compare, or use a method with a name")
        }
    }

    private func rejectDuplicateSignature(of function: FunctionDecl, owner: TypeRef?, isStatic: Bool = false) {
        let labels = function.parameters.map { $0.label ?? "_" }.joined(separator: ":")
        let types = function.parameters.map { specializationKey($0.variable.type) }.joined(separator: ",")
        let ownerName = owner.map(specializationKey) ?? ""
        let scopePrefix = owner == nil && function.isBelowInternalAccess && files.count > 1 ? "file\(currentFileIndex):" : ""
        let signature = "\(scopePrefix)\(isStatic ? "static " : "")\(ownerName).\(function.name)(\(labels))(\(types))\(specializationKey(function.result))"
        if !signatures.insert(signature).inserted {
            report(.ambiguous, at: function.position, item: "invalid redeclaration of '\(function.name)'")
        }
    }

    private func inTypeScope<Value>(of owner: TypeRef?, _ body: () throws -> Value) rethrows -> Value {
        guard let owner else { return try body() }
        let outer = scope
        let typeScope = Scope(parent: memberScopeParent(of: owner))
        typeScope.staticOwner = owner
        scope = typeScope
        defer { scope = outer }
        return try body()
    }

    private func rejectFunctionFeatures(_ node: FunctionDeclSyntax, at position: Int32, allowsViewBuilder: Bool = false, isSpecialized: Bool = false) {
        if !isSpecialized, node.genericParameterClause != nil || node.genericWhereClause != nil {
            report(.unsupportedSyntax, at: position, item: "generic function", alternative: "write the function with concrete types, one for each type it is used with")
        }
        if !node.attributes.isEmpty, !allowsViewBuilder, text(of: node.attributes) != "@MainActor" {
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
        defersDefaults: Bool = false,
        substitutions: [String: TypeRef]? = nil,
        inoutPolicy: InoutParameterPolicy = .rejected("inout parameter of a local function")
    ) throws {
        let openedStart = openedSomeViewThunks.count
        defer { recordErasedCallee(function, infers: Array(openedSomeViewThunks[min(openedStart, openedSomeViewThunks.count)...])) }
        for parameter in clause.parameters where !isSkippedMetatypeParameter(parameter, substitutions: substitutions) {
            if parameter.ellipsis != nil {
                throw failure(.unsupportedSyntax, at: position(of: parameter), item: "variadic parameter")
            }
            let inoutBase = inoutParameterBase(parameter.type)
            if inoutBase != nil {
                declareInoutParameter(of: function, parameter, policy: inoutPolicy)
            }
            isResolvingParameterType = true
            let resolvedType = Result { try parameterType(inoutBase ?? parameter.type) }
            isResolvingParameterType = false
            let type = try resolvedType.get()
            let isViewBuilder = checkErasedParameterAttributes(parameter, type: type)
            let isBindingParameter = if case .stateBox = type { true } else { false }
            if isBindingParameter, let value = parameter.defaultValue?.value {
                report(.unsupportedSyntax, at: position(of: value), item: "default value of a Binding parameter", alternative: "pass the binding at every call")
            }
            let firstName = parameter.firstName.text
            let internalName = parameter.secondName?.text ?? firstName
            let label: String? = parameter.firstName.tokenKind == .wildcard ? nil : firstName
            if internalName != "_", functionScope.variables[internalName] != nil {
                report(.ambiguous, at: position(of: parameter), item: "invalid redeclaration of '\(internalName)'")
            }
            let variable = Variable(name: internalName, isMutable: function.inoutParameter == function.parameters.count, type: type, owner: function)
            if isViewBuilder {
                viewBuilderParameters.insert(ObjectIdentifier(variable))
            }
            if isNonEscapingFunctionType(parameter.type, resolved: type) {
                nonEscapingParameters.insert(ObjectIdentifier(variable))
            }
            var defaultValue: Expr?
            if isBindingParameter {
                defaultValue = nil
            } else if inoutBase != nil {
                defaultValue = nil
            } else if let value = parameter.defaultValue?.value, defersDefaults {
                let placeholder = Expr(.nilLiteral, type: type, position: position(of: value))
                pendingParameterDefaults.append(
                    PendingParameterDefault(placeholder: placeholder, value: value, type: type, owner: defaultValueOwner, fieldOwner: fieldDefaultOwner, function: function, isViewBuilder: isViewBuilder)
                )
                defaultValue = placeholder
            } else if let value = parameter.defaultValue?.value {
                defaultValue = try attributingReads(to: function, at: position(of: value)) {
                    try parameterDefault(value, type: type, owner: defaultValueOwner, isLocalFunction: function.parent != nil, function: function, isViewBuilder: isViewBuilder)
                }
            }
            function.parameters.append(Parameter(label: label, variable: variable, defaultValue: defaultValue))
            functionScope.variables[internalName] = variable
        }
        if let returnClause {
            function.result = try resolveType(returnClause.type)
        }
    }

    private func parameterDefault(_ value: ExprSyntax, type: TypeRef, owner: TypeRef?, isLocalFunction: Bool, function: FunctionDecl, isViewBuilder: Bool) throws -> Expr {
        let start = solver.variableCount
        defer { finishStatement(typeVariablesFrom: start) }
        let resolved = try inTypeScope(of: owner) {
            if let erased = try erasedDefault(value, type: type, function: function, isViewBuilder: isViewBuilder) {
                return erased
            }
            return try coerce(try expression(value, expected: type), to: type, syntax: value)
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

    private func attributingReads<Result>(to function: FunctionDecl, at position: Int32, _ body: () throws -> Result) rethrows -> Result {
        let outerFunction = defaultValueFunction
        let outerPosition = defaultValuePosition
        defaultValueFunction = function
        defaultValuePosition = position
        defer {
            defaultValueFunction = outerFunction
            defaultValuePosition = outerPosition
        }
        return try body()
    }

    func resolveParameterDefaults() {
        defer {
            fieldDefaultOwner = nil
            defaultValuePosition = nil
            defaultValueFunction = nil
        }
        while !pendingParameterDefaults.isEmpty {
            let pending = pendingParameterDefaults.removeFirst()
            withFileContext(fileIndex(of: pending.value)) {
            refillSpeculationBudgetOutsideProbes()
            fieldDefaultOwner = pending.fieldOwner
            defaultValuePosition = position(of: pending.value)
            defaultValueFunction = pending.function
            isResolvingPublicDefault = hasPackageModules && pending.function.isPublic && currentModule != nil
            defer { isResolvingPublicDefault = false }
            let reportedBefore = diagnostics.count
            guard let resolved = try? parameterDefault(pending.value, type: pending.type, owner: pending.owner, isLocalFunction: false, function: pending.function, isViewBuilder: pending.isViewBuilder) else {
                if diagnostics.count == reportedBefore {
                    report(.unsupportedSyntax, at: pending.placeholder.position, item: "default value \(text(of: pending.value))")
                }
                return
            }
            pending.placeholder.kind = resolved.kind
            pending.placeholder.type = resolved.type
            resolvedDefaultValues.append(pending.placeholder)
            defaultValueRoots.append(resolved)
            }
        }
    }

    func resolveFieldDefaultsReadingGlobals() {
        postponesFieldDefaultsReadingGlobals = false
        pendingStaticInitializers = lateStaticInitializers
        lateStaticInitializers = []
        resolveStaticInitializers()
        guard !lateFieldDefaults.isEmpty else { return }
        pendingFieldDefaults = lateFieldDefaults
        lateFieldDefaults = []
        resolveFieldDefaults()
        rejectDefaultValuesThatContainThemselves()
    }

    private func variableNames(in tree: SourceFileSyntax) -> Set<String> {
        var names: Set<String> = []
        for item in tree.statements {
            guard case .decl(let declaration) = item.item, let variable = declaration.as(VariableDeclSyntax.self) else { continue }
            for binding in variable.bindings {
                if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text {
                    names.insert(name)
                    topLevelBindings[name] = binding
                }
            }
        }
        return names
    }

    func readsTopLevelVariable(_ value: ExprSyntax) -> Bool {
        guard !topLevelVariableNames.isEmpty else { return false }
        return value.tokens(viewMode: .sourceAccurate).contains { token in
            guard case .identifier(let name) = token.tokenKind else { return false }
            return topLevelVariableNames.contains(name)
        }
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
        if node.signature.effectSpecifiers?.asyncSpecifier != nil || !node.attributes.isEmpty || node.genericParameterClause != nil {
            report(.unsupportedSyntax, at: at, item: "initializer with effects, attributes or generics")
        }
        let function = FunctionDecl(name: "init", position: at)
        effectSpecifiers(node.signature.effectSpecifiers, of: function)
        applyAccess(node.modifiers, to: function)
        let functionScope = Scope(parent: memberScopeParent(of: owner))
        defaultValueOwner = owner
        do {
            try fillSignature(of: function, node.signature.parameterClause, nil, scope: functionScope, defersDefaults: true, inoutPolicy: .rejected("inout parameter of an initializer"))
        } catch {}
        defaultValueOwner = nil
        recordInitializerInference(function, of: structure)
        function.result = owner
        prepareSelf(of: function, owner: structure.classStorage.map { .structure($0) } ?? owner, isMutable: true, scope: functionScope)
        function.isMutating = false
        allFunctions.append(function)
        let table = members[ObjectIdentifier(structure)]
        table?.initializers.append(function)
        if !keepsMemberwiseInitializer {
            table?.hasExplicitInitializer = true
        }

        guard let body = node.body else { return }
        enqueueDeferredBody { [unowned self] in
            initializerSelf = function.selfVariable
            let firstNewFunction = allFunctions.count
            resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
            if let selfVariable = initializerSelf {
                InitializationFlow(resolver: self, function: function, structure: structure, selfVariable: selfVariable).run()
                rejectSelfUsesInStateViewInitializer(function, structure: structure, selfVariable: selfVariable, functionsSince: firstNewFunction)
            }
            initializerSelf = nil
        }
    }

    private func addMemberwiseInitializer(for structure: StructDecl) {
        guard let table = members[ObjectIdentifier(structure)], !table.hasExplicitInitializer else { return }
        let function = FunctionDecl(name: "init", position: 0)
        for field in structure.fields where field.isMutable || !field.hasDefault {
            let variable = Variable(name: field.name, isMutable: false, type: field.type, owner: function)
            let defaultValue = field.hasDefault ? Expr(.fieldDefault(field), type: field.type, position: 0) : nil
            function.parameters.append(Parameter(label: field.name, variable: variable, defaultValue: defaultValue))
            if viewBuilderFields[ObjectIdentifier(structure)]?.contains(field.name) == true {
                viewBuilderParameters.insert(ObjectIdentifier(variable))
            }
        }
        recordInitializerInference(function, of: structure)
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
        let functionScope = Scope(parent: memberScopeParent(of: owner))
        let isViewBody = isViewHelper(annotation, owner: owner)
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
            let getters = list.filter { $0.accessorSpecifier.tokenKind == .keyword(.get) }
            let setters = list.filter { $0.accessorSpecifier.tokenKind == .keyword(.set) }
            guard getters.count == 1, let getter = getters.first, let body = getter.body, setters.count <= 1,
                  getters.count + setters.count == list.count else {
                report(.unsupportedSyntax, at: at, item: "computed property observer or accessor other than get and set", alternative: "write get { } and set { }")
                return
            }
            if getter.effectSpecifiers != nil || getter.modifier != nil || !getter.attributes.isEmpty {
                report(.unsupportedSyntax, at: at, item: "getter with effects or modifiers")
            }
            statements = body.statements
            if let setter = setters.first {
                declareComputedSetter(setter, of: function, owner: owner, modifiers: modifiers, isViewBody: isViewBody)
            }
        }
        enqueueDeferredBody { [unowned self] in
            if isViewBody {
                if function.name != "body" { viewHelpers.append(function) }
                let isBuilderBody = isBuilder || (function.name == "body" && !isModifierOrStyle(owner) && declaresConformanceWhereWritten(binding, to: "View"))
                resolveViewBody(of: function, statementsOf: statements, scope: functionScope, isBuilder: isBuilderBody)
            } else {
                resolveBody(of: function, statementsOf: statements, scope: functionScope)
            }
        }
    }

    private func declareComputedSetter(_ accessor: AccessorDeclSyntax, of getter: FunctionDecl, owner: TypeRef, modifiers: DeclModifierListSyntax, isViewBody: Bool) {
        let at = position(of: accessor)
        guard case .structure(let structure) = owner, !structure.isClass, !isViewBody, let body = accessor.body else {
            report(.unsupportedSyntax, at: at, item: "a setter here", alternative: "write a computed property with set { } only in a struct that is not a view")
            return
        }
        if accessor.effectSpecifiers != nil || accessor.modifier != nil || !accessor.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "setter with effects, modifiers or attributes")
        }
        if modifiers.contains(where: { $0.name.text == "nonmutating" || $0.name.text == "mutating" }) {
            report(.unsupportedSyntax, at: at, item: "mutating or nonmutating on a computed property")
        }
        let parameterName = accessor.parameters?.name.text
        let function = FunctionDecl(name: getter.name, position: at)
        applyAccess(modifiers, to: function)
        let functionScope = Scope(parent: memberScopeParent(of: owner))
        prepareSelf(of: function, owner: owner, isMutable: true, scope: functionScope)
        let newValue = Variable(name: parameterName ?? "newValue", isMutable: false, type: getter.result, owner: function)
        function.parameters = [Parameter(label: nil, variable: newValue, defaultValue: nil)]
        functionScope.variables[newValue.name] = newValue
        function.result = .void
        allFunctions.append(function)
        membersTable(of: owner)?.setters[getter.name] = function
        setterNames.insert(getter.name)
        enqueueDeferredBody { [unowned self] in
            resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
        }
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

    func isViewHelper(_ annotation: TypeSyntax, owner: TypeRef?) -> Bool {
        guard text(of: annotation) == "some View", case .structure(let structure)? = owner else { return false }
        return viewStructs[ObjectIdentifier(structure)] != nil || customStyleStructs[ObjectIdentifier(structure)] != nil
            || viewModifierStructs[ObjectIdentifier(structure)] != nil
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
            let diagnosticCount = diagnostics.count
            defer { finishStatement(typeVariablesFrom: start) }
            do {
                if solver.shallow(result) == .void {
                    return [.expression(try expression(value))]
                }
                let converted = try coerce(try expression(value, expected: result), to: result, syntax: value)
                return [.returnValue(converted, position: position(of: value))]
            } catch {
                noteAbort(since: diagnosticCount, at: position(of: value))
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
