import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let maximumExtremeArguments = 128
private let enumeratedSequenceMethods: Set<String> = ["map", "filter", "compactMap", "forEach", "reduce", "contains", "allSatisfy", "first", "min", "max", "sorted"]

struct CallArgument {
    let label: String?
    let value: ExprSyntax
    let position: Int32
    var isTrailingClosure = false
}

struct CallArguments {
    let items: [CallArgument]
}

extension Resolver {
    func arguments(of node: FunctionCallExprSyntax) throws -> CallArguments {
        var items = node.arguments.map {
            CallArgument(label: $0.label?.text, value: $0.expression, position: position(of: $0))
        }
        if let trailing = node.trailingClosure {
            items.append(CallArgument(label: nil, value: ExprSyntax(trailing), position: position(of: trailing), isTrailingClosure: true))
        } else if let extra = node.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "multiple trailing closures")
        }
        for extra in node.additionalTrailingClosures {
            items.append(CallArgument(label: extra.label.tokenKind == .wildcard ? nil : extra.label.text, value: ExprSyntax(extra.closure), position: position(of: extra), isTrailingClosure: extra.label.tokenKind != .wildcard))
        }
        return CallArguments(items: items)
    }

    func call(_ node: FunctionCallExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: node.calledExpression)
        if let refusal = timerConstructionFailure(node) ?? timerOperatorFailure(node) {
            throw refusal
        }
        if let cancellation = try timerCancellation(node) {
            return cancellation
        }
        let callArguments = try arguments(of: node)
        if let task = try taskCall(node, callArguments, at: at) {
            return task
        }
        switch node.calledExpression.as(ExprSyntaxEnum.self) {
        case .declReferenceExpr(let callee):
            return try namedCall(callee.baseName.text, callArguments, expected: expected, at: at)
        case .memberAccessExpr(let member):
            return try memberCall(member, callArguments, expected: expected)
        case .arrayExpr(let type):
            return try emptyArrayCall(type, callArguments, at: at)
        case .dictionaryExpr(let type):
            return try emptyDictionaryCall(type, callArguments, at: at)
        case .genericSpecializationExpr(let specialization):
            return try specializedCall(specialization, callArguments, expected: expected, at: at)
        default:
            let callee = try expression(node.calledExpression)
            return try closureCall(callee, callArguments, at: at)
        }
    }

    private func specializedCall(_ node: GenericSpecializationExprSyntax, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr {
        let name = text(of: node.expression)
        if visibleGenericDeclaration(name) != nil {
            let specialized = try specializedType(name, node.genericArgumentClause, at: at)
            return try namedCall(typeName(of: specialized), callArguments, expected: expected, at: at)
        }
        let types = try node.genericArgumentClause.arguments.map { argument -> TypeRef in
            guard case .type(let type) = argument.argument else {
                throw failure(.unsupportedType, at: at, item: "generic argument \(text(of: argument))")
            }
            return try resolveType(type)
        }
        if isSetName(name), types.count == 1 {
            return try setInitializer(callArguments, element: types[0], expected: expected, at: at)
        }
        if isDictionaryName(name), types.count == 2 {
            return try dictionaryInitializer(callArguments, explicit: (types[0], types[1]), expected: expected, at: at)
        }
        if let alternative = unsupportedTypeAlternative(name), knownUnsupportedTypes.contains(name) {
            throw failure(.unsupportedType, at: at, item: "type \(name)", alternative: alternative)
        }
        throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: node))")
    }

    private func emptyArrayCall(_ type: ArrayExprSyntax, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard type.elements.count == 1, let element = type.elements.first?.expression.as(DeclReferenceExprSyntax.self),
              callArguments.items.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "array construction \(text(of: type))")
        }
        let elementType = try resolveType(TypeSyntax(IdentifierTypeSyntax(name: element.baseName)))
        return Expr(.arrayLiteral([]), type: .array(elementType), position: at)
    }

    private func namedCall(_ name: String, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr {
        if isMixedViewName(name) {
            return try mixedViewInitializer(name, callArguments, at: at) { try structInitializer($0, callArguments, at: at) }
        }
        if visibleGenericDeclaration(name) != nil, lookup(name) == nil {
            guard let specialized = expectedSpecialization(of: name, expected) else {
                throw missingTypeArguments(name, at: at)
            }
            return try namedCall(typeName(of: specialized), callArguments, expected: expected, at: at)
        }
        let found = lookup(name)
        if let base = try libraryExtensionFileScopeBase(name, found: found, at: at) {
            return try methodCall(name, base: base, node: nil, callArguments, at: at)
        }
        if isFileScopeOrMissing(found) {
            try rejectGlobalShadowedByViewMember(name, at: at)
        }
        switch found {
        case .variable(let variable):
            recordUse(of: variable)
            if let function = variable.localFunction {
                let values = try applied(function, callArguments, at: at)
                return Expr(.localCall(variable, function, values), type: function.result, position: at)
            }
            let callee = Expr(.variable(variable), type: variable.type, position: at)
            return try closureCall(callee, callArguments, at: at)
        case .selfMember(let selfVariable, let type):
            recordUse(of: selfVariable)
            let base = Expr(.variable(selfVariable), type: type, position: at)
            if let table = membersTable(of: type), let methods = table.methods[name] {
                return try method(methods, name: name, base: base, callArguments, at: at)
            }
            if let template = membersTable(of: type)?.genericMethods[name] {
                return try genericMethodCall(template, base: base, callArguments, expected: expected, at: at)
            }
            if let provided = try protocolMemberBase(name, of: base, at: at), let methods = provided.table.methods[name] {
                return try method(methods, name: name, base: provided.base, callArguments, at: at)
            }
            return try closureCall(try valueMember(name, base: base, at: at), callArguments, at: at)
        case .alias(let pair, let field):
            return try closureCall(pairField(pair, field, at: at), callArguments, at: at)
        case .valueAlias(let make):
            return try closureCall(try make(), callArguments, at: at)
        case .misplacedMember(let owner, let isStatic):
            throw misplacedMember(name, owner: owner, isStatic: isStatic, at: at)
        case .staticMember(let owner):
            if let call = try staticMethodCall(name, of: owner, callArguments, at: at) { return call }
            if case .enumeration(let enumeration) = owner, isEnumCase(name, of: owner) {
                return try enumConstruction(enumeration, name, arguments: callArguments, at: at)
            }
            throw failure(.unknownName, at: at, item: name)
        case nil:
            break
        }
        let hasGlobalFunction = visibleGlobalFunctions(name) != nil
        if !hasGlobalFunction, let call = try foundationDateCall(name, callArguments, expected: expected, at: at) {
            return call
        }
        try rejectGeometryProxyConstruction(name, at: at)
        if !hasGlobalFunction, let call = try geometryCall(name, callArguments, at: at) {
            return call
        }
        if !hasGlobalFunction, let call = try pathCall(name, callArguments, at: at) {
            return call
        }
        if !hasGlobalFunction, let call = try foundationJSONCall(name, callArguments, at: at) {
            return call
        }
        if !hasGlobalFunction, let call = try foundationNetworkCall(name, callArguments, at: at) {
            if name == "URL" { recordLiteralURL(callArguments) }
            return call
        }
        if let template = visibleGenericGlobalFunction(name) {
            return try genericGlobalCall(template, callArguments, expected: expected, at: at)
        }
        if let overloads = visibleGlobalFunctions(name) {
            let function = try selectOverload(overloads, callArguments, name: name, at: at)
            if function.inoutParameter != nil {
                return try inoutFunctionCall(function, base: nil, callArguments, at: at)
            }
            return Expr(.call(function, try applied(function, callArguments, at: at)), type: function.result, position: at)
        }
        if let type = nominalType(named: name) {
            return try nominalInitializer(type, callArguments, at: at)
        }
        if name == "Self", let owner = enclosingNominalType() {
            return try nominalInitializer(owner, callArguments, at: at)
        }
        if name == uuidTypeName {
            return try uuidInitializer(callArguments, at: at)
        }
        if isIndexSetName(name) {
            return try indexSetInitializer(callArguments, at: at)
        }
        if isSetName(name) {
            return try setInitializer(callArguments, element: nil, expected: expected, at: at)
        }
        if isDictionaryName(name) {
            return try dictionaryInitializer(callArguments, explicit: nil, expected: expected, at: at)
        }
        if foundationCollectionTypes.contains(name) {
            throw failure(.unsupportedType, at: at, item: "type \(name)", alternative: unsupportedTypeAlternative(name))
        }
        if name == "Array" {
            return try arrayInitializer(callArguments, expected: expected, at: at)
        }
        if importsSwiftUI, name == "Binding" {
            throw unsupportedBindingConstruction(nil, at: at)
        }
        if (importsSwiftUI && swiftUIViewNames.contains(name)) || (importsCharts && chartsTypeNames.contains(name)) || isCapabilityViewName(name) {
            if let context = viewArgumentContext {
                throw failure(.unsupportedSyntax, at: at, item: "view \(name) passed as an argument", alternative: closureSpelling(of: context, view: name))
            }
            throw failure(.unsupportedSyntax, at: at, item: "view \(name) outside a view builder", alternative: "write it inside var body")
        }
        return try builtinFunction(name, callArguments, at: at)
    }

    func nominalInitializer(_ type: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        switch solver.shallow(type) {
        case .structure(let structure):
            return try structInitializer(structure, callArguments, at: at)
        case .enumeration(let enumeration):
            return try rawValueInitializer(enumeration, callArguments, at: at)
        default:
            throw failure(.unsupportedSyntax, at: at, item: "initializer of \(solver.describe(type))")
        }
    }

    private func rawValueInitializer(_ enumeration: EnumDecl, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "rawValue" else {
            throw failure(.unsupportedSyntax, at: at, item: "enum initializer \(enumeration.name)(...)", alternative: "write a case, as in \(enumeration.name).name")
        }
        guard let rawType = enumRawTypes[ObjectIdentifier(enumeration)] else {
            throw failure(.unsupportedSyntax, at: at, item: "\(enumeration.name)(rawValue:) on an enum without a raw type", alternative: "declare a String or Int raw type, as in enum \(enumeration.name): String")
        }
        guard let initializer = synthesizedRawInitializers[ObjectIdentifier(enumeration)] else {
            if let getter = members[ObjectIdentifier(enumeration)]?.computed["rawValue"], solver.isPoisoned(getter.result) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "\(enumeration.name)(rawValue:) on an enum that declares its own rawValue")
        }
        let value = try coerce(try expression(argument.value, expected: rawType), to: rawType, syntax: argument.value)
        return Expr(.call(initializer, [value]), type: initializer.result, position: at)
    }

    private func uuidInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard importsSwiftUI else {
            throw failure(.unknownName, at: at, item: uuidTypeName, alternative: uuidImportAlternative)
        }
        if callArguments.items.isEmpty {
            return Expr(.builtin(.uuidRandom, []), type: .uuid, position: at)
        }
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "uuidString" else {
            let labels = callArguments.items.map { "\($0.label ?? "_"):" }.joined()
            throw failure(.unsupportedMember, at: at, item: "UUID(\(labels))", alternative: "write UUID() or UUID(uuidString:)")
        }
        let text = try coerce(try expression(argument.value, expected: .string), to: .string, syntax: argument.value)
        return Expr(.builtin(.uuidParse, [text]), type: .optional(.uuid), position: at)
    }

    private func closureSpelling(of context: (owner: String, label: String?), view: String) -> String {
        if context.owner.hasPrefix(".accessibility"), view == "Text" {
            return "pass the string itself, as in \(context.owner)(\"...\")"
        }
        guard let label = context.label else {
            return "write it inside a trailing closure, as in \(context.owner) { \(view)(...) }"
        }
        return "use a labeled trailing closure, as in \(context.owner) { ... } \(label): { \(view)(...) }"
    }

    func isFileScopeOrMissing(_ found: NameLookup?) -> Bool {
        switch found {
        case .variable(let variable): variable.isFileScope
        case .selfMember, .staticMember, .alias, .valueAlias, .misplacedMember: false
        case nil: true
        }
    }

    private func extremeCall(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count >= 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes two or more unlabeled arguments")
        }
        guard callArguments.items.count <= maximumExtremeArguments else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name) with \(callArguments.items.count) arguments, more than the limit of \(maximumExtremeArguments)",
                alternative: "nest the calls, as in \(name)(\(name)(a, b), c)"
            )
        }
        let first = try expression(callArguments.items[0].value)
        if isDeclaredComparable(first.type) {
            let rest = try callArguments.items.dropFirst().map { argument in
                try coerce(try expression(argument.value, expected: first.type), to: first.type, syntax: argument.value)
            }
            return try orderingExtremeCall(name, [first] + rest, type: first.type, at: at)
        }
        var result = first
        for argument in callArguments.items.dropFirst() {
            let next = try expression(argument.value, expected: first.type)
            guard solver.unify(first.type, next.type) else {
                throw failure(.typeMismatch, at: at, item: "\(name) arguments must have the same type")
            }
            result = Expr(.builtin(name == "min" ? .minimum : .maximum, [result, next]), type: first.type, position: at)
        }
        deferredChecks.append(.numericArgument(first.type, item: name, position: at))
        return result
    }

    private func builtinFunction(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        switch name {
        case "print":
            return try printCall(callArguments, at: at)
        case "abs":
            let value = try singleArgument(callArguments, name: name, at: at)
            deferredChecks.append(.numericArgument(value.type, item: name, position: at))
            return Expr(.builtin(.absolute, [value]), type: value.type, position: at)
        case "min", "max":
            return try extremeCall(name, callArguments, at: at)
        case "withAnimation" where importsSwiftUI:
            return try withAnimationCall(callArguments, at: at)
        case "withTransaction" where importsSwiftUI:
            throw failure(.unsupportedMember, at: at, item: "function withTransaction", alternative: "use withAnimation(_:_:)")
        case "Int", "Double":
            return try numericConversion(name == "Int" ? .int : .double, callArguments, at: at)
        case "CGFloat" where importsSwiftUI:
            return try floatConversion(callArguments, at: at)
        case "Character":
            return try characterInitializer(callArguments, at: at)
        case "String":
            if let conversion = try stringDataConversion(callArguments, at: at) {
                return conversion
            }
            return try stringInitializer(callArguments, at: at)
        default:
            if let call = try mathFunction(name, callArguments, at: at) {
                return call
            }
            if knownUnsupportedFunctions.contains(name) {
                throw failure(.unsupportedMember, at: at, item: "function \(name)", alternative: name == "zip" ? "loop over indices, as in for index in a.indices" : nil)
            }
            if knownUnsupportedTypes.contains(name) {
                throw failure(.unsupportedType, at: at, item: "type \(name)", alternative: unsupportedTypeAlternative(name))
            }
            if let selfType = currentFunction.selfVariable?.type, case .structure(let storage) = solver.shallow(selfType),
               let owner = classOwners[ObjectIdentifier(storage)], members[ObjectIdentifier(owner)]?.methods[name] != nil,
               let failure = selfMemberInClassInitializer(name, of: storage, at: at) {
                throw failure
            }
            try requireVisibleTopLevelName(name, at: at)
            throw failure(.unknownName, at: at, item: name, alternative: unknownNameAlternative(name))
        }
    }

    private func singleArgument(_ callArguments: CallArguments, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one unlabeled argument")
        }
        return try expression(argument.value)
    }

    private func printCall(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        var values: [Expr] = []
        for argument in callArguments.items {
            if let label = argument.label {
                throw failure(.unsupportedMember, at: argument.position, item: "print argument \(label):")
            }
            let value = try describedGeometry(try expression(argument.value))
            deferredChecks.append(.describable(value.type, position: argument.position, value: value, owner: currentFunction))
            values.append(value)
        }
        return Expr(.builtin(.print, values), type: .void, position: at)
    }

    func structInitializerCall(_ structure: StructDecl, _ node: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        try structInitializer(structure, try arguments(of: node), at: at)
    }

    func structInitializer(_ structure: StructDecl, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        try rejectCapabilityStructureInitializer(structure, at: at)
        if structure === structs["ContentView"], !isMakingRootInstance {
            rootViewCreations.insert(at)
        }
        guard let table = members[ObjectIdentifier(structure)] else {
            throw failure(.unknownName, at: at, item: structure.name)
        }
        let isCreatedByABuilder = isBuildingView
        isBuildingView = false
        defer { isBuildingView = isCreatedByABuilder }
        if structure.fields.contains(where: \.isStateBox), !isCreatedByABuilder {
            throw failure(.unsupportedSyntax, at: at, item: "creating a view with @State or @Binding here", alternative: "write \(structure.name) directly in a view builder")
        }
        if isCreatedByABuilder {
            recordViewCreatedInBuilder(structure)
        }
        let isDelegating = isResolvingDelegatingInitializer
        isResolvingDelegatingInitializer = false
        let candidates = visibleOverloads(table.initializers, in: .structure(structure))
        let function = try selectOverload(candidates, callArguments, name: "\(structure.name).init", at: at, isDelegating: isDelegating)
        let values = try applied(function, callArguments, at: at, isDelegating: isDelegating)
        let labels = Set(callArguments.items.compactMap(\.label))
        let isMemberwise = !table.hasExplicitInitializer && function === table.memberwiseInitializer
        let usesPrivateMemberwise = isMemberwise && !callArguments.items.isEmpty
            && structure.fields.contains { $0.isPrivate && (!$0.hasDefault || labels.contains($0.name)) }
        let usesFileprivateMemberwise = isMemberwise && !callArguments.items.isEmpty
            && structure.fields.contains { $0.accessRank == .fileprivate && (!$0.hasDefault || labels.contains($0.name)) }
        try requireAccess(
            isPrivate: function.isPrivate || usesPrivateMemberwise,
            isFileprivate: (function.isBelowInternalAccess && !function.isPrivate) || usesFileprivateMemberwise,
            isPublic: !isMemberwise && function.isPublic,
            declaredIn: isMemberwise ? typeFile[ObjectIdentifier(structure)] : functionFile[ObjectIdentifier(function)],
            in: .structure(structure),
            "\(structure.name).init",
            at: at
        )
        if !isMemberwise {
            if structure.isClass {
                requireMainActorClassAccess(structure, "init", at: at)
            }
            return Expr(.call(function, values), type: .structure(structure), position: at)
        }
        if let storage = structure.classStorage {
            requireMainActorClassAccess(structure, "init", at: at)
            let defaults = storage.fields.map { Expr(.fieldDefault($0), type: $0.type, position: at) }
            return newObject(structure, contents: Expr(.structInit(storage, defaults), type: .structure(storage), position: at), at: at)
        }
        if callArguments.items.isEmpty {
            let defaults = structure.fields.map { Expr(.fieldDefault($0), type: $0.type, position: at) }
            return Expr(.structInit(structure, defaults), type: .structure(structure), position: at)
        }
        var fieldValues: [Expr] = []
        var nextParameter = 0
        for field in structure.fields {
            if field.isMutable || !field.hasDefault {
                fieldValues.append(values[nextParameter])
                nextParameter += 1
            } else {
                fieldValues.append(Expr(.fieldDefault(field), type: field.type, position: at))
            }
        }
        return Expr(.structInit(structure, fieldValues), type: .structure(structure), position: at)
    }

    private func memberCall(_ node: MemberAccessExprSyntax, _ callArguments: CallArguments, expected: TypeRef?) throws -> Expr {
        let name = node.declName.baseName.text
        let at = position(of: node.declName)
        if node.declName.argumentNames != nil {
            throw failure(.unsupportedSyntax, at: at, item: "compound name \(text(of: node.declName))", alternative: "write \(name)(...)")
        }
        guard let baseSyntax = node.base else {
            return try implicitMember(name, arguments: callArguments, expected: expected, at: at)
        }
        if let namespace = try capabilityNamespace(baseSyntax) {
            return try capabilityStaticCall(namespace, name, callArguments, at: at)
        }
        if let owner = libraryExtensionStaticOwner(baseSyntax), let call = try staticMethodCall(name, of: owner, callArguments, at: at) {
            return call
        }
        if let owner = try typeReference(baseSyntax) {
            if let nested = try qualifiedNestedType(name, in: owner, at: at) {
                return try nominalInitializer(nested, callArguments, at: at)
            }
            if let call = try staticMethodCall(name, of: owner, callArguments, at: at) {
                return call
            }
            if name == "init" {
                return try nominalInitializer(owner, callArguments, at: at)
            }
            if case .enumeration(let enumeration) = solver.shallow(owner) {
                return try enumConstruction(enumeration, name, arguments: callArguments, at: at)
            }
            throw failure(.unsupportedMember, at: at, item: "static member \(typeName(of: owner)).\(name)")
        }
        if let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text, isFoundationDateName(typeName) {
            throw failure(.unsupportedMember, at: at, item: "static method \(typeName).\(name)", alternative: typeName == dateTypeName ? "use Date() or Date(timeIntervalSince1970:)" : calendarAlternative)
        }
        if let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text, lookup(typeName) == nil {
            if let call = try numberTypeStaticCall(typeName, name, callArguments, at: at) {
                return call
            }
            if ["Int", "Double", "String", "Bool", "Array", uuidTypeName].contains(typeName) || isIndexSetName(typeName) {
                throw failure(.unsupportedMember, at: at, item: "static member \(typeName).\(name)")
            }
            if importsSwiftUI, typeName == "Binding" {
                throw unsupportedBindingConstruction(name, at: at)
            }
        }
        if let chainType = implicitChainType(baseSyntax, expected: expected) {
            let base = try expression(baseSyntax, expected: chainType)
            let result = try methodCall(name, base: base, node: node, callArguments, at: at)
            guard solver.shallow(result.type) == solver.shallow(chainType) else {
                throw failure(.typeMismatch, at: at, item: "implicit member chain ending in \(name), whose result is not \(solver.describe(chainType))", alternative: "write the type, as in \(solver.describe(chainType))\(text(of: baseSyntax))")
            }
            return result
        }
        let tupleElement = labeledTupleElement(of: expected)
        let base = try expression(baseSyntax, expected: tupleElement != nil && elementPreservingMethods.contains(name) ? expected : nil)
        settleLiteralBase(base)
        if let call = try mutatingCallThroughDictionary(base: base, name: name, at: at, call: { place in
            try self.methodCall(name, base: place, node: node, callArguments, at: at)
        }) {
            return call
        }
        mapResultHint = name == "map" ? tupleElement : nil
        defer { mapResultHint = nil }
        let outerExpectation = methodCallExpectation
        methodCallExpectation = expected
        defer { methodCallExpectation = outerExpectation }
        return try methodCall(name, base: base, node: node, callArguments, at: at)
    }

    private func labeledTupleElement(of expected: TypeRef?) -> TypeRef? {
        guard let expected, case .array(let element) = solver.shallow(expected),
              case .structure(let structure) = solver.shallow(element), tupleStructureIDs.contains(ObjectIdentifier(structure)) else {
            return nil
        }
        return element
    }

    private func implicitChainType(_ baseSyntax: ExprSyntax, expected: TypeRef?) -> TypeRef? {
        guard let member = baseSyntax.as(MemberAccessExprSyntax.self), member.base == nil, let expected else { return nil }
        var type = solver.shallow(expected)
        while case .optional(let wrapped) = type {
            type = solver.shallow(wrapped)
        }
        return solver.isUnresolved(type) ? nil : type
    }

    private func methodCall(_ name: String, base: Expr, node: MemberAccessExprSyntax?, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if isTimerPublisher(base.type) {
            throw timerMemberFailure(name, at: at)
        }
        if !libraryExtensionMembers.isEmpty, let methods = libraryExtensionMembers[solver.shallow(base.type)]?.methods[name] {
            return try method(methods, name: name, base: base, callArguments, at: at)
        }
        if solver.shallow(base.type) == .date {
            return try dateMethod(name, base: base, callArguments, at: at)
        }
        if let call = try geometryMethod(name, base: base, callArguments, at: at) {
            return call
        }
        if let call = try scrollProxyMethod(name, base: base, callArguments, at: at) {
            return call
        }
        if let call = try pathMethod(name, base: base, callArguments, at: at) {
            return call
        }
        if let call = try graphicsContextMethod(name, base: base, callArguments, at: at) {
            return call
        }
        if isCalendar(base.type) {
            return try calendarMethod(name, calendar: base, callArguments, at: at)
        }
        if isJSONDecoder(base.type) {
            return try decoderMethod(name, base: base, callArguments, at: at)
        }
        if isJSONEncoder(base.type) {
            return try encoderMethod(name, base: base, callArguments, at: at)
        }
        if let call = try networkMethod(name, base: base, callArguments, at: at) {
            return call
        }
        if isData(base.type) {
            throw failure(.unsupportedMember, at: at, item: "Data.\(name)", alternative: "use count or isEmpty, turn it into a String with String(decoding: data, as: UTF8.self), or decode it with JSONDecoder")
        }
        if solver.shallow(base.type) == .string, name == "data", importsSwiftUI {
            return try stringToData(base, callArguments, at: at)
        }
        if isTimeZone(base.type) {
            throw failure(.unsupportedMember, at: at, item: "TimeZone.\(name)", alternative: "read identifier")
        }
        if let enumerated = enumeratedPairs(base) {
            guard enumeratedSequenceMethods.contains(name) else {
                throw failure(.unsupportedMember, at: at, item: "\(name) on enumerated()", alternative: "wrap it in Array(...) first")
            }
            return try arrayMethod(name, base: enumerated.pairs, element: enumerated.element, callArguments, at: at)
        }
        switch solver.shallow(base.type) {
        case .structure, .enumeration:
            if let table = membersTable(of: base.type), let methods = table.methods[name] {
                return try method(methods, name: name, base: base, callArguments, at: at)
            }
            if let template = membersTable(of: base.type)?.genericMethods[name] {
                return try genericMethodCall(template, base: base, callArguments, expected: methodCallExpectation, at: at)
            }
            if let provided = try protocolMemberBase(name, of: base, at: at), let methods = provided.table.methods[name] {
                return try method(methods, name: name, base: provided.base, callArguments, at: at)
            }
            return try closureCall(try valueMember(name, base: base, at: at), callArguments, at: at)
        case .swiftUIValue(let type):
            guard let node else {
                throw failure(.unsupportedMember, at: at, item: "\(type).\(name) without a base", alternative: "write self.\(name)")
            }
            return try firstClassValueMethod(node, receiver: base, type: type)
        case .array(let element):
            return try arrayMethod(name, base: base, element: element, callArguments, at: at)
        case .string, .substring, .character:
            return try textMethod(name, base: base, callArguments, at: at)
        case .int, .double:
            return try numberMethod(name, base: base, callArguments, at: at)
        case .sequence(let kind, let element):
            return try sequenceMethod(name, kind: kind, base: base, element: element, callArguments, at: at)
        case .range(let closed):
            return try rangeMethod(name, closed: closed, base: base, callArguments, at: at)
        case .uuid:
            throw failure(.unsupportedMember, at: at, item: "UUID.\(name)", alternative: "read uuidString")
        case .stateBox:
            throw bindingMethodCall(name, base: base, at: at)
        case .bool where name == "toggle":
            guard callArguments.items.isEmpty else {
                throw failure(.wrongArguments, at: at, item: "toggle takes no arguments")
            }
            try requireMutable(base, at: at, item: "toggle on an immutable value")
            return Expr(.builtin(.boolToggle, [base]), type: .void, position: at)
        case .variable where solver.isPoisoned(base.type):
            throw ResolveAbort()
        case .variable:
            throw failure(.ambiguous, at: at, item: "cannot infer the type of the base of .\(name)")
        case .optional(let wrapped) where name == "map":
            return try optionalMap(base: base, wrapped: wrapped, callArguments, at: at)
        case .optional(let wrapped) where name == "flatMap":
            return try optionalFlatMap(base: base, wrapped: wrapped, callArguments, at: at)
        case .optional:
            throw failure(.typeMismatch, at: at, item: "optional value must be unwrapped to call \(name)")
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)")
        }
    }

    private func method(_ overloads: [FunctionDecl], name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if case .structure(let structure) = solver.shallow(base.type),
           let field = structure.fields.first(where: { $0.name == name }),
           case .function = solver.shallow(field.type) {
            throw failure(.unsupportedSyntax, at: at, item: "call to \(name), which is both a closure property and a method")
        }
        let outerReading = isReadingViewHelper
        isReadingViewHelper = false
        defer { isReadingViewHelper = outerReading }
        let function = try selectOverload(visibleOverloads(overloads, in: base.type), callArguments, name: name, at: at)
        try requireFunctionAccess(function, in: base.type, name, at: at)
        if function.isMutating, let program = programProtocol(of: base.type), !isExistentialWrap(base) {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "mutating requirement \(name) called through any \(program.name)",
                alternative: "keep the value's concrete type, or make the conforming type a final class whose method changes its properties"
            )
        }
        if function.result == .view, !outerReading {
            throw failure(.unsupportedMember, at: at, item: "view helper \(name) used as a value", alternative: "use it directly in a view builder")
        }
        if function.inoutParameter != nil {
            return try inoutFunctionCall(function, base: base, callArguments, at: at)
        }
        let values = try applied(function, callArguments, at: at)
        if function.isMutating {
            try requireMutable(base, at: at, item: "\(name) on an immutable value")
            return Expr(.mutatingCall(function, target: base, values), type: function.result, position: at)
        }
        return Expr(.call(function, [base] + values), type: function.result, position: at)
    }

    func arrayMethod(_ name: String, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if let call = try extendedArrayMethod(name, base: base, element: element, callArguments, at: at) {
            return call
        }
        if let call = try offsetArrayMethod(name, base: base, callArguments, at: at) {
            return call
        }
        switch name {
        case "append":
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
                throw failure(.wrongArguments, at: at, item: "append takes one unlabeled argument")
            }
            try requireMutable(base, at: at, item: "append on an immutable array")
            let value = try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
            return Expr(.builtin(.arrayAppend, [base, value]), type: .void, position: at)
        case "removeLast":
            guard callArguments.items.isEmpty else {
                throw failure(.wrongArguments, at: at, item: "removeLast takes no arguments")
            }
            try requireMutable(base, at: at, item: "removeLast on an immutable array")
            return Expr(.builtin(.arrayRemoveLast, [base]), type: element, position: at)
        case "insert" where callArguments.items.first?.label == "contentsOf":
            throw failure(.unsupportedMember, at: at, item: "insert(contentsOf:at:)", alternative: "insert the elements one at a time")
        case "removeFirst" where !callArguments.items.isEmpty:
            throw failure(.unsupportedMember, at: at, item: "removeFirst(_:)", alternative: "call removeFirst() in a loop")
        case "removeAll" where callArguments.items.first?.label == "keepingCapacity":
            throw failure(.unsupportedMember, at: at, item: "removeAll(keepingCapacity:)", alternative: "call removeAll()")
        case "insert":
            guard callArguments.items.count == 2, callArguments.items[0].label == nil, callArguments.items[1].label == "at" else {
                throw failure(.wrongArguments, at: at, item: "insert takes a value and at: an index")
            }
            try requireMutable(base, at: at, item: "insert on an immutable array")
            let value = try coerce(try expression(callArguments.items[0].value, expected: element), to: element, syntax: callArguments.items[0].value)
            let index = try coerce(try expression(callArguments.items[1].value, expected: .int), to: .int, syntax: callArguments.items[1].value)
            return Expr(.builtin(.arrayInsert, [base, value, index]), type: .void, position: at)
        case "remove":
            guard callArguments.items.count == 1, callArguments.items[0].label == "at" else {
                throw failure(.wrongArguments, at: at, item: "remove takes at: an index")
            }
            try requireMutable(base, at: at, item: "remove on an immutable array")
            let index = try coerce(try expression(callArguments.items[0].value, expected: .int), to: .int, syntax: callArguments.items[0].value)
            return Expr(.builtin(.arrayRemoveAt, [base, index]), type: element, position: at)
        case "removeFirst" where callArguments.items.isEmpty:
            try requireMutable(base, at: at, item: "removeFirst on an immutable array")
            let zero = Expr(.integerLiteral(0, 0), type: .int, position: at)
            return Expr(.builtin(.arrayRemoveAt, [base, zero]), type: element, position: at)
        case "removeAll" where callArguments.items.isEmpty:
            try requireMutable(base, at: at, item: "removeAll on an immutable array")
            return Expr(.builtin(.arrayRemoveAll, [base]), type: .void, position: at)
        case "removeAll":
            try requireMutable(base, at: at, item: "removeAll on an immutable array")
            return try removeAllLoop(base: base, element: element, callArguments, at: at)
        case "sorted":
            return try sortedLoop(base: base, element: element, callArguments, at: at)
        case "enumerated":
            guard callArguments.items.isEmpty else {
                throw failure(.wrongArguments, at: at, item: "enumerated takes no arguments")
            }
            return enumeratedLoop(base: base, element: element, at: at)
        case "max", "min":
            return try extremeLoop(isMaximum: name == "max", base: base, element: element, callArguments, at: at)
        case "firstIndex":
            return try firstIndexLoop(base: base, element: element, callArguments, at: at)
        case "compactMap":
            return try compactMapLoop(base: base, element: element, callArguments, at: at)
        case "forEach":
            return try forEachLoop(base: base, element: element, callArguments, at: at)
        case "joined":
            return try joinedLoop(base: base, element: element, callArguments, at: at)
        case "contains" where isPredicateCall(callArguments):
            return try predicateLoop(.contains, base: base, element: element, callArguments, at: at)
        case "first" where isPredicateCall(callArguments):
            return try predicateLoop(.first, base: base, element: element, callArguments, at: at)
        case "allSatisfy":
            return try predicateLoop(.allSatisfy, base: base, element: element, callArguments, at: at)
        case "filter":
            return try predicateLoop(.filter, base: base, element: element, callArguments, at: at)
        case "map":
            return try mapLoop(base: base, element: element, callArguments, at: at)
        case "reduce":
            return try reduceLoop(base: base, element: element, callArguments, at: at)
        case "contains":
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
                throw failure(.unsupportedMember, at: at, item: "Array.contains with these arguments")
            }
            let value = try coerce(try expression(argument.value, expected: element), to: element, syntax: argument.value)
            deferredChecks.append(.containable(element, method: "contains", position: at))
            return Expr(.builtin(.arrayContains, [base, value]), type: .bool, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Array.\(name)")
        }
    }

    private func closureCall(_ callee: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if let action = try environmentActionCall(callee, callArguments, at: at) {
            return action
        }
        guard case .function(let parameters, let result) = solver.shallow(callee.type) else {
            if solver.isPoisoned(callee.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "cannot call a value of type \(solver.describe(callee.type))")
        }
        if let inoutValue = inoutValueType(parameters: parameters, result: result) {
            return try inoutClosureCall(callee, value: inoutValue, callArguments, at: at)
        }
        guard parameters.count == callArguments.items.count else {
            throw failure(.wrongArguments, at: at, item: "expected \(parameters.count) arguments")
        }
        var values: [Expr] = []
        for (argument, parameter) in zip(callArguments.items, parameters) {
            if argument.label != nil {
                throw failure(.wrongArguments, at: argument.position, item: "closure calls take no argument labels")
            }
            values.append(try coerce(try expression(argument.value, expected: parameter), to: parameter, syntax: argument.value))
        }
        return Expr(.closureCall(callee, values), type: result, position: at)
    }

    private func labelsMatch(_ function: FunctionDecl, _ callArguments: CallArguments) -> Bool {
        var remaining = callArguments.items[...]
        for parameter in function.parameters {
            if let argument = remaining.first, matches(argument, parameter) {
                remaining.removeFirst()
            } else if parameter.defaultValue == nil {
                return false
            }
        }
        return remaining.isEmpty
    }

    private func matches(_ argument: CallArgument, _ parameter: Parameter) -> Bool {
        if argument.isTrailingClosure, argument.label == nil {
            return acceptsFunction(parameter.variable.type) || parameter.defaultValue == nil
        }
        return argument.label == parameter.label
    }

    private func acceptsFunction(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .function: true
        case .optional(let wrapped): acceptsFunction(wrapped)
        default: false
        }
    }

    func selectOverload(_ overloads: [FunctionDecl], _ callArguments: CallArguments, name: String, at: Int32, isDelegating: Bool = false) throws -> FunctionDecl {
        let matching = overloads.filter { labelsMatch($0, callArguments) }
        if matching.count == 1 { return matching[0] }
        if matching.isEmpty {
            throw failure(.wrongArguments, at: at, item: "no overload of \(name) accepts these arguments")
        }
        var viable: [(function: FunctionDecl, score: Int)] = []
        for function in matching {
            guard spendSpeculation() else {
                throw failure(.ambiguous, at: at, item: "call to \(name) is too complex to resolve")
            }
            if let score = speculativeScore(of: function, callArguments, at: at, isDelegating: isDelegating) {
                viable.append((function, score))
            }
        }
        guard let best = viable.map(\.score).min() else {
            throw failure(.typeMismatch, at: at, item: "no overload of \(name) accepts these argument types")
        }
        let winners = viable.filter { $0.score == best }
        guard winners.count == 1 else {
            throw failure(.ambiguous, at: at, item: "ambiguous call to \(name)")
        }
        return winners[0].function
    }

    private func speculativeScore(of function: FunctionDecl, _ callArguments: CallArguments, at: Int32, isDelegating: Bool) -> Int? {
        let speculation = beginSpeculation()
        defer { endSpeculation() }
        defer { undo(speculation) }
        do {
            _ = try applied(function, callArguments, at: at, isDelegating: isDelegating)
        } catch {
            return nil
        }
        guard diagnostics.count == speculation.counts.diagnostics else { return nil }
        return (solver.nonDefaultLiterals - speculation.solverMark.nonDefaultLiterals) * 2
            + (solver.optionalPromotions - speculation.solverMark.optionalPromotions)
    }

    func applied(_ function: FunctionDecl, _ callArguments: CallArguments, at: Int32, isDelegating: Bool = false) throws -> [Expr] {
        var remaining = callArguments.items[...]
        var values: [Expr] = []
        values.reserveCapacity(function.parameters.count)
        for (index, parameter) in function.parameters.enumerated() {
            let type = parameter.variable.type
            if let argument = remaining.first, matches(argument, parameter) {
                remaining.removeFirst()
                if index == function.inoutParameter {
                    values.append(try inoutArgumentPlace(argument, of: function, type: type))
                    continue
                }
                let erased = try erasedArgument(argument.value, type: type, isBuilder: viewBuilderParameters.contains(ObjectIdentifier(parameter.variable)), callee: isDelegating ? nil : function, escapes: escapes(parameter))
                let value = try erased ?? coerce(try preresolvedArgument(argument.value) ?? (escapes(parameter) ? escapingArgument(argument.value, expected: type) : expression(argument.value, expected: type)), to: type, syntax: argument.value)
                if !nonEscapingParameters.contains(ObjectIdentifier(parameter.variable)) {
                    try rejectEscapingNonEscapingParameter(value, at: argument.position, into: "an escaping parameter of \(function.name)")
                }
                values.append(value)
            } else if let defaultValue = parameter.defaultValue {
                values.append(Expr(.defaultArgument(defaultValue), type: type, position: at))
            } else {
                throw failure(
                    .wrongArguments,
                    at: remaining.first?.position ?? at,
                    item: "missing argument \(parameter.label.map { "\($0):" } ?? "for parameter") in call to \(function.name)"
                )
            }
        }
        if let extra = remaining.first {
            throw failure(.wrongArguments, at: extra.position, item: "extra argument in call to \(function.name)")
        }
        if !isDelegating {
            try checkErasedInference(function, at: at)
        }
        return values
    }

    func closure(_ node: ClosureExprSyntax, expected: TypeRef?) throws -> Expr {
        let isEscaping = nextClosureEscapes
        nextClosureEscapes = false
        let at = position(of: node)
        let function = FunctionDecl(name: "closure", position: at)
        function.parent = currentFunction
        closureSyntaxes[ObjectIdentifier(function)] = node
        if let effects = pendingClosureEffects {
            function.isAsync = effects.isAsync
            function.isThrowing = effects.isThrowing
            pendingClosureEffects = nil
        }
        allFunctions.append(function)

        var expectedParameters: [TypeRef]?
        var expectedResult: TypeRef?
        var contextual = expected
        while let current = contextual, case .optional(let wrapped) = solver.shallow(current) {
            contextual = wrapped
        }
        if let expected = contextual, case .function(let parameters, let result) = solver.shallow(expected) {
            expectedParameters = parameters
            expectedResult = result
        } else if let expected = contextual, !solver.isUnresolved(expected) {
            throw failure(.typeMismatch, at: at, item: "closure used where \(solver.describe(expected)) is expected")
        }

        let closureScope = Scope(parent: scope)
        let inoutValue = expectedParameters.flatMap { parameters in expectedResult.flatMap { inoutValueType(parameters: parameters, result: $0) } }
        if let inoutValue {
            expectedParameters = [inoutValue]
            expectedResult = .void
            try rejectInoutCaptures(in: node)
        }
        try fillClosureSignature(node, of: function, expectedParameters, scope: closureScope, mutableParameters: inoutValue != nil)
        if let annotation = node.signature?.returnClause?.type {
            function.result = try resolveType(annotation)
            if let expectedResult, !solver.unify(function.result, expectedResult) {
                throw failure(.typeMismatch, at: at, item: "closure result does not match the expected type")
            }
        } else {
            function.result = expectedResult ?? solver.fresh()
        }

        if isEscaping { escapingClosures.append(function) }
        withClosureContext(function, scope: closureScope) {
            function.body = closureBody(node, function: function)
        }
        if isEscaping { escapingClosures.removeLast() }
        if let inoutValue {
            finishInoutClosure(function, value: inoutValue, at: at)
        }
        for parameter in function.parameters {
            deferredChecks.append(.inferred(parameter.variable.type, item: "closure parameter", position: at))
        }
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    func withClosureContext<Result>(_ function: FunctionDecl, scope closureScope: Scope, _ body: () throws -> Result) rethrows -> Result {
        let outerScope = scope
        let outerFunction = currentFunction
        let outerJumps = jumps
        let outerChain = chain
        let outerReading = isReadingViewHelper
        let outerDefaultValueFunction = defaultValueFunction
        var outerChecks = deferredChecks
        scope = Scope(parent: closureScope)
        currentFunction = function
        jumps = []
        chain = nil
        isReadingViewHelper = false
        defaultValueFunction = nil
        deferredChecks = []
        defer {
            scope = outerScope
            defaultValueFunction = outerDefaultValueFunction
            currentFunction = outerFunction
            jumps = outerJumps
            chain = outerChain
            isReadingViewHelper = outerReading
            outerChecks.append(contentsOf: deferredChecks)
            deferredChecks = outerChecks
        }
        return try body()
    }

    private func closureBody(_ node: ClosureExprSyntax, function: FunctionDecl) -> [Stmt] {
        let items = node.statements
        if items.count == 1, let item = items.first, case .expr(let value) = item.item, !isAssignment(value),
           !value.is(IfExprSyntax.self), !value.is(SwitchExprSyntax.self) {
            return singleExpressionClosure(value, function: function)
        }
        if items.count == 1, case .stmt(let statement)? = items.first?.item, let value = statement.as(ExpressionStmtSyntax.self)?.expression,
           isValueForm(value), solver.isUnresolved(function.result), !voidBranchingClosures.contains(node.id),
           let body = branchingClosureValue(value, in: node.id, function: function) {
            return body
        }
        let resolved = statements(items, isTopLevel: false)
        if solver.isUnresolved(function.result), !containsValueReturn(resolved) {
            _ = solver.unify(function.result, .void)
        }
        if solver.shallow(function.result) != .void, !solver.isUnresolved(function.result), !alwaysExits(resolved) {
            report(.missingReturn, at: position(of: node.rightBrace), item: "missing return in closure")
        }
        return resolved
    }

    private func branchingClosureValue(_ value: ExprSyntax, in closure: SyntaxIdentifier, function: FunctionDecl) -> [Stmt]? {
        let speculation = beginSpeculation()
        defer { endSpeculation() }
        guard let resolved = try? expression(value, expected: function.result) else { return [] }
        guard diagnostics.count == speculation.counts.diagnostics, solver.shallow(resolved.type) == .void else {
            return [.returnValue(resolved, position: position(of: value))]
        }
        undo(speculation)
        voidBranchingClosures.insert(closure)
        return nil
    }

    private func singleExpressionClosure(_ value: ExprSyntax, function: FunctionDecl) -> [Stmt] {
        let start = solver.variableCount
        do {
            if solver.shallow(function.result) == .void {
                let resolved = try expression(value)
                solver.applyLiteralDefaults(from: start)
                return [.expression(resolved)]
            }
            let resolved = try expression(value, expected: function.result)
            let converted = try coerce(resolved, to: function.result, syntax: value)
            return [.returnValue(converted, position: position(of: value))]
        } catch {
            return []
        }
    }

    private func containsValueReturn(_ body: [Stmt]) -> Bool {
        body.contains { statement in
            switch statement {
            case .returnValue(let value, _):
                return value != nil
            case .ifElse(_, let then, let otherwise):
                return containsValueReturn(then) || containsValueReturn(otherwise)
            case .guardElse(_, let otherwise):
                return containsValueReturn(otherwise)
            case .block(let inner), .whileLoop(_, let inner, _), .repeatWhile(let inner, _, _), .forArray(_, _, let inner, _),
                 .optionalChained(_, _, let inner):
                return containsValueReturn(inner)
            case .forRange(_, _, _, _, let inner, _, _):
                return containsValueReturn(inner)
            case .switchOver(_, let cases, _):
                return cases.contains { containsValueReturn($0.body) }
            default:
                return false
            }
        }
    }

    func fillClosureSignature(
        _ node: ClosureExprSyntax,
        of function: FunctionDecl,
        _ expected: [TypeRef]?,
        scope closureScope: Scope,
        mutableParameters: Bool = false
    ) throws {
        let at = position(of: node)
        if let signature = node.signature {
            if signature.capture != nil {
                throw failure(.unsupportedSyntax, at: at, item: "closure capture list")
            }
            if let effects = signature.effectSpecifiers, effects.asyncSpecifier != nil || effects.throwsClause != nil {
                throw failure(.unsupportedSyntax, at: at, item: "closure effect specifier")
            }
        }
        var names: [(String, TypeRef?)] = []
        switch node.signature?.parameterClause {
        case .simpleInput(let list):
            names = list.map { ($0.name.text, nil) }
        case .parameterClause(let clause):
            for parameter in clause.parameters {
                let name = parameter.secondName?.text ?? parameter.firstName.text
                names.append((name, try parameter.type.map { try resolveType($0) }))
            }
        case nil:
            closureScope.shorthandClosure = node.id
            let used = shorthandParameterCount(node)
            if let expected, expected.count != used {
                throw failure(.typeMismatch, at: at, item: "closure uses \(used) arguments, its context expects \(expected.count)")
            }
            names = (0..<used).map { ("$\($0)", nil) }
        }
        if let expected, expected.count == 1, names.count == 2, isPair(expected[0]), names.allSatisfy({ $0.1 == nil }) {
            let pair = Variable(name: "$pair", isMutable: false, type: expected[0], owner: function)
            function.parameters.append(Parameter(label: nil, variable: pair, defaultValue: nil))
            try bindPairAliases(names.map { $0.0 == "_" ? nil : $0.0 }, to: pair, in: closureScope, at: at)
            return
        }
        if let expected, expected.count != names.count {
            throw failure(.typeMismatch, at: at, item: "closure takes \(names.count) parameters, expected \(expected.count)")
        }
        for (index, (name, annotation)) in names.enumerated() {
            let type = annotation ?? expected?[index] ?? solver.fresh()
            if let annotation, let expectedType = expected?[index], !solver.unify(annotation, expectedType) {
                throw failure(.typeMismatch, at: at, item: "closure parameter \(name) has the wrong type")
            }
            if name != "_", closureScope.variables[name] != nil {
                throw failure(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            }
            let variable = Variable(name: name, isMutable: mutableParameters, type: type, owner: function)
            function.parameters.append(Parameter(label: nil, variable: variable, defaultValue: nil))
            closureScope.variables[name] = variable
        }
    }

    func shorthandParameterCount(_ node: ClosureExprSyntax) -> Int {
        let finder = ShorthandFinder(viewMode: .sourceAccurate)
        finder.walk(node.statements)
        return finder.count
    }
}

private final class ShorthandFinder: SyntaxVisitor {
    var count = 0

    override func visit(_ node: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        let name = node.baseName.text
        if name.hasPrefix("$"), let index = Int(name.dropFirst()) {
            count = max(count, index + 1)
        }
        return .skipChildren
    }
}

private let elementPreservingMethods: Set<String> = ["sorted", "filter"]

let knownUnsupportedFunctions: Set<String> = [
    "stride", "zip", "fatalError", "precondition", "assert", "debugPrint", "dump", "readLine", "repeatElement", "type",
]
