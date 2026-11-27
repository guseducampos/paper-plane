import EngineDiagnostics
import EngineIR
import SwiftSyntax

let maximumGenericSpecializations = 64
let maximumTotalGenericSpecializations = 512
private let maximumSpecializationNesting = 8
private let allowedGenericConstraints: Set<String> = ["Decodable", "Hashable", "Equatable", "Identifiable", "Sendable"]
private let genericAlternative = "give each generic parameter no constraint or one of Decodable, Hashable, Equatable, Identifiable and Sendable, with no where clause"

extension Resolver {
    func recordGenericTypeDeclaration(_ declaration: DeclSyntax) -> Bool {
        let parts: (name: String, clause: GenericParameterClauseSyntax?, whereClause: GenericWhereClauseSyntax?)
        if let node = declaration.as(StructDeclSyntax.self) {
            parts = (node.name.text, node.genericParameterClause, node.genericWhereClause)
        } else if let node = declaration.as(EnumDeclSyntax.self) {
            parts = (node.name.text, node.genericParameterClause, node.genericWhereClause)
        } else {
            return false
        }
        guard let clause = parts.clause, parts.whereClause == nil, genericDeclarations[parts.name] == nil else { return false }
        let isMixedView = isMixedViewClause(clause, of: declaration)
        guard isMixedView || isSupportedGenericClause(clause) else { return false }
        if let repeated = repeatedGenericParameter(in: clause) {
            report(.ambiguous, at: position(of: repeated), item: "invalid redeclaration of '\(repeated.name.text)'")
            return true
        }
        genericDeclarations[parts.name] = declaration
        if isMixedView {
            mixedViewDeclarations[parts.name] = MixedViewDeclaration(syntax: declaration)
        }
        return true
    }

    private func repeatedGenericParameter(in clause: GenericParameterClauseSyntax) -> GenericParameterSyntax? {
        var seen: Set<String> = []
        return clause.parameters.first { !seen.insert($0.name.text).inserted }
    }

    private func isSupportedGenericClause(_ clause: GenericParameterClauseSyntax) -> Bool {
        clause.parameters.allSatisfy { parameter in
            guard parameter.attributes.isEmpty, parameter.specifier == nil else { return false }
            guard let constraint = parameter.inheritedType else { return true }
            return allowedGenericConstraints.contains(text(of: constraint))
        }
    }

    func genericParameters(of declaration: DeclSyntax) -> [(name: String, constraint: String?)] {
        let clause = declaration.as(StructDeclSyntax.self)?.genericParameterClause ?? declaration.as(EnumDeclSyntax.self)?.genericParameterClause
        return clause?.parameters.map { ($0.name.text, $0.inheritedType.map { text(of: $0) }) } ?? []
    }

    private func genericParameterNames(of declaration: DeclSyntax) -> [String] {
        genericParameters(of: declaration).map(\.name)
    }

    func substitutedGenericParameter(_ name: String) -> TypeRef? {
        if let substituted = substitutedFunctionParameter(name) { return substituted }
        if let erased = erasedViewParameter(name) { return erased }
        guard !specializationParameters.isEmpty else { return nil }
        for type in outerTypeChain(from: currentTypeContext()) {
            guard let identity = nominalIdentity(type), let parameters = specializationParameters[identity] else { continue }
            if let found = parameters[name] { return found }
        }
        return nil
    }

    func missingTypeArguments(_ name: String, at: Int32) -> ResolveAbort {
        let count = genericDeclarations[name].map { genericParameterNames(of: $0).count } ?? 1
        let example = Array(repeating: "Int", count: count).joined(separator: ", ")
        return failure(
            .unsupportedType,
            at: at,
            item: "generic type \(name) without its type arguments",
            alternative: "write the type with its arguments where it is declared or created, as in let value: \(name)<\(example)> = ... or \(name)<\(example)>(...)"
        )
    }

    func expectedSpecialization(of name: String, _ expected: TypeRef?) -> TypeRef? {
        guard let expected, let identity = nominalIdentity(solver.shallow(expected)), specializationParameters[identity] != nil,
              let declaration = genericDeclarations[name], specializationsBySyntax[declaration.id]?.contains(solver.shallow(expected)) == true else { return nil }
        return solver.shallow(expected)
    }

    func specializedType(_ name: String, _ clause: GenericArgumentClauseSyntax, at: Int32) throws -> TypeRef {
        if mixedViewDeclarations[name] != nil {
            throw failure(.unsupportedType, at: at, item: "\(name)\(text(of: clause)) written with type arguments", alternative: "write \(name)(...) and let its arguments decide its types")
        }
        let arguments = try clause.arguments.map { argument -> TypeRef in
            guard case .type(let type) = argument.argument else {
                throw failure(.unsupportedType, at: at, item: "generic argument \(text(of: argument))")
            }
            return try resolveType(type)
        }
        return try specialization(of: name, arguments: arguments, at: at)
    }

    func specialization(of name: String, arguments: [TypeRef], at: Int32) throws -> TypeRef {
        let key = "\(name)<\(arguments.map { solver.describe($0) }.joined(separator: ", "))>"
        let lookupKey = "\(name)<\(arguments.map(specializationKey).joined(separator: ", "))>"
        if let existing = specializationsByKey[lookupKey] { return existing }
        guard let declaration = genericDeclarations[name] else {
            throw failure(.unsupportedType, at: at, item: "type \(key)")
        }
        let parameters = genericParameterNames(of: declaration)
        guard parameters.count == arguments.count else {
            throw failure(.wrongArguments, at: at, item: "\(key) needs \(parameters.count) type argument\(parameters.count == 1 ? "" : "s")")
        }
        try checkConstraints(of: declaration, named: name, arguments: arguments, at: at)
        guard acceptsNewSpecializations || functionSubstitutions.isEmpty else {
            throw failure(.unsupportedType, at: at, item: "type \(key) written with a generic function's type parameter", alternative: "use \(name) with concrete types, or pass its value to the function instead")
        }
        guard acceptsNewSpecializations else {
            throw failure(.unsupportedType, at: at, item: "type \(key), which is only formed while the program runs", alternative: "write \(key) in a type annotation or a call such as \(key)(...)")
        }
        guard specializationDepth < maximumSpecializationNesting else {
            specializationLimitReached = true
            throw failure(.unsupportedType, at: position(of: declaration), item: "generic type \(name), which uses itself with other type arguments", alternative: "use \(name) only with the type arguments the program writes")
        }
        guard specializationsByKey.count < maximumTotalGenericSpecializations else {
            specializationLimitReached = true
            throw failure(.unsupportedSyntax, at: at, item: "more than \(maximumTotalGenericSpecializations) generic types formed, counting those formed to check each generic declaration", alternative: "use fewer generic types that use each other")
        }
        guard specializationsByKey.count - archetypeSpecializations < maximumGenericSpecializations else {
            specializationLimitReached = true
            throw failure(.unsupportedSyntax, at: at, item: "more than \(maximumGenericSpecializations) uses of generic types with different type arguments", alternative: "use fewer combinations of type arguments")
        }
        guard let type = declareNominal(declaration, named: key, registeredAs: lookupKey, outer: nil, declaredTypes: declaredTypeNames, generics: false),
              let identity = nominalIdentity(type) else { throw ResolveAbort() }
        specializationsByKey[lookupKey] = type
        specializationKeys[identity] = lookupKey
        setPrintedName("\(name)<\(arguments.map { solver.runtimeName($0) }.joined(separator: ", "))>", of: type)
        specializationsBySyntax[declaration.id, default: []].append(type)
        specializationParameters[identity] = Dictionary(zip(parameters, arguments), uniquingKeysWith: { first, _ in first })
        recordMixedViewThunks(of: name, identity: identity, arguments: Dictionary(zip(parameters, arguments), uniquingKeysWith: { first, _ in first }))
        specializationDepth += 1
        defer { specializationDepth -= 1 }
        withDeclarationContext(type) {
            specializeUses(in: Syntax(declaration))
        }
        return type
    }

    func setPrintedName(_ name: String, of type: TypeRef) {
        switch type {
        case .structure(let declaration): declaration.printedName = name
        case .enumeration(let declaration): declaration.printedName = name
        default: break
        }
    }

    func specializeGenericTypeUses(_ tree: SourceFileSyntax) {
        guard !genericDeclarations.isEmpty else { return }
        acceptsNewSpecializations = true
        defer { acceptsNewSpecializations = false }
        for declaration in genericDeclarations.values.sorted(by: { $0.position < $1.position }) {
            checkAgainstConstraints(declaration)
        }
        for item in tree.statements {
            if case .decl(let declaration) = item.item, isGenericDeclaration(declaration) { continue }
            specializeUses(in: Syntax(item))
        }
    }

    private func isGenericDeclaration(_ declaration: DeclSyntax) -> Bool {
        genericDeclarations.values.contains { $0.id == declaration.id }
    }

    func specializeUses(in root: Syntax) {
        let finder = GenericUseFinder(names: Set(genericDeclarations.keys))
        finder.walk(root)
        for use in finder.uses {
            let context = enclosingNominal(of: use.node, below: root)
            withDeclarationContext(context ?? currentTypeContext()) {
                let mark = diagnostics.count
                specializationLimitReached = false
                do {
                    _ = try specializedType(use.name, use.clause, at: position(of: use.node))
                } catch {
                    if !specializationLimitReached, diagnostics.count > mark {
                        diagnostics.removeSubrange(mark...)
                    }
                }
            }
        }
    }

    private func enclosingNominal(of node: Syntax, below root: Syntax) -> TypeRef? {
        var chain: [DeclSyntax] = []
        var current = node.parent
        while let candidate = current, candidate.id != root.id {
            if let declaration = candidate.as(DeclSyntax.self), memberBlock(of: declaration) != nil || declaration.is(ExtensionDeclSyntax.self) {
                chain.append(declaration)
            }
            current = candidate.parent
        }
        var type = root.as(DeclSyntax.self).flatMap { isGenericDeclaration($0) ? currentTypeContext() : nil }
        for declaration in chain.reversed() {
            if let extended = extendedNominal(declaration) {
                type = extended
            } else if let owner = type, let name = nominalName(of: declaration), let nested = nestedType(name, in: owner) {
                type = nested
            } else if !isGenericDeclaration(declaration), let declared = nominalTypesBySyntax[declaration.id] {
                type = declared
            }
        }
        return type
    }

    private func extendedNominal(_ declaration: DeclSyntax) -> TypeRef? {
        guard let node = declaration.as(ExtensionDeclSyntax.self), let extended = node.extendedType.as(IdentifierTypeSyntax.self),
              extended.genericArgumentClause == nil else { return nil }
        let name = extended.name.text
        if let structure = structs[name] { return .structure(structure) }
        if let enumeration = enums[name] { return .enumeration(enumeration) }
        return nil
    }
}

private struct GenericUse {
    let name: String
    let clause: GenericArgumentClauseSyntax
    let node: Syntax
}

private final class GenericUseFinder: SyntaxVisitor {
    let names: Set<String>
    var uses: [GenericUse] = []

    init(names: Set<String>) {
        self.names = names
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        if let clause = node.genericArgumentClause, names.contains(node.name.text) {
            uses.append(GenericUse(name: node.name.text, clause: clause, node: Syntax(node)))
        }
        return .visitChildren
    }

    override func visit(_ node: GenericSpecializationExprSyntax) -> SyntaxVisitorContinueKind {
        if let name = node.expression.as(DeclReferenceExprSyntax.self)?.baseName.text, names.contains(name) {
            uses.append(GenericUse(name: name, clause: node.genericArgumentClause, node: Syntax(node)))
        }
        return .visitChildren
    }
}

extension Resolver {
    private func checkAgainstConstraints(_ declaration: DeclSyntax) {
        let name = declaration.as(StructDeclSyntax.self)?.name.text ?? declaration.as(EnumDeclSyntax.self)?.name.text ?? ""
        let at = position(of: declaration)
        rejectStaticStoredProperties(in: declaration, of: name)
        let parameters = genericParameters(of: declaration)
        for parameter in parameters where declaredTypeNames.contains(parameter.name) {
            report(
                .unsupportedSyntax,
                at: at,
                item: "generic parameter \(parameter.name) of \(name), named like a type the program declares",
                alternative: "rename the generic parameter or the type"
            )
            return
        }
        let mixed = mixedViewDeclarations[name]
        let archetypes = parameters.map { parameter -> TypeRef in
            if mixed != nil, parameter.constraint == "View" { return .structure(makeErasedThunk(named: parameter.name)) }
            return archetype(named: parameter.name, constraint: parameter.constraint, at: at)
        }
        let mark = specializationsByKey.count
        specializationLimitReached = false
        let checked = try? specialization(of: name, arguments: archetypes, at: at)
        archetypeSpecializations += specializationsByKey.count - mark
        if let mixed, let checked {
            mixed.archetype = checked
            mixed.archetypeArguments = Dictionary(zip(parameters.map(\.name), archetypes), uniquingKeysWith: { first, _ in first })
        }
    }

    private func rejectStaticStoredProperties(in declaration: DeclSyntax, of name: String) {
        guard let block = memberBlock(of: declaration) else { return }
        for member in block.members {
            guard let variable = member.decl.as(VariableDeclSyntax.self),
                  variable.modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) }) else { continue }
            for binding in variable.bindings where binding.accessorBlock == nil {
                report(
                    .unsupportedSyntax,
                    at: position(of: binding),
                    item: "static stored property in generic type \(name)",
                    alternative: "declare it at the top level or in a type that is not generic"
                )
            }
        }
    }

    var archetypeKeyMarker: String { "#" }

    func archetype(named name: String, constraint: String?, at: Int32) -> TypeRef {
        let structure = StructDecl(name: name)
        let identity = ObjectIdentifier(structure)
        allStructs.append(structure)
        archetypes.insert(identity)
        archetypeKeys[identity] = "\(name)\(archetypeKeyMarker)\(archetypeKeys.count)"
        archetypeConstraints[identity] = constraint
        members[identity] = NominalMembers()
        switch constraint {
        case "Equatable":
            equatableDeclarations[identity] = EquatableDeclaration(position: at, requiresHashable: false)
        case "Hashable":
            equatableDeclarations[identity] = EquatableDeclaration(position: at, requiresHashable: true)
        case "Decodable":
            registerDecodableStruct(structure, at: at)
        case "Encodable":
            registerEncodableStruct(structure, at: at)
        case "Codable":
            registerDecodableStruct(structure, at: at)
            registerEncodableStruct(structure, at: at)
        case "Identifiable":
            let identifier = archetype(named: "\(name).ID", constraint: "Hashable", at: at)
            structure.fields = [StructField(name: "id", isMutable: false, type: identifier, hasDefault: false)]
            identifiableStructs[identity] = at
        case let constraint?:
            registerArchetypeConformance(.structure(structure), to: constraint)
        default:
            break
        }
        return .structure(structure)
    }

    func specializationKey(_ type: TypeRef) -> String {
        switch solver.shallow(type) {
        case .array(let element): "[\(specializationKey(element))]"
        case .optional(let wrapped): "\(specializationKey(wrapped))?"
        case .stateBox(let value): "Binding<\(specializationKey(value))>"
        case .sequence(let kind, let element): "\(kind)<\(specializationKey(element))>"
        case .function(let parameters, let result): "(\(parameters.map(specializationKey).joined(separator: ", "))) -> \(specializationKey(result))"
        case .structure(let declaration): nominalSpecializationKey(declaration, type)
        case .enumeration(let declaration): specializationKeys[ObjectIdentifier(declaration)] ?? solver.runtimeName(type)
        default: solver.runtimeName(type)
        }
    }

    private func nominalSpecializationKey(_ declaration: StructDecl, _ type: TypeRef) -> String {
        let identity = ObjectIdentifier(declaration)
        if let key = archetypeKeys[identity] ?? specializationKeys[identity] { return key }
        if solver.keyValuePairs.contains(identity) || solver.structuralPairs.contains(identity) {
            return "(\(declaration.fields.map { specializationKey($0.type) }.joined(separator: ", ")))"
        }
        return solver.runtimeName(type)
    }

    func checkConstraints(of declaration: DeclSyntax, named name: String, arguments: [TypeRef], at: Int32) throws {
        for (parameter, argument) in zip(genericParameters(of: declaration), arguments) {
            guard let constraint = parameter.constraint, constraint != "View" || !isErasedView(argument) else { continue }
            if constraint == "Sendable" {
                genericSendableArguments.append((argument, "\(name)'s parameter \(parameter.name)", at))
                continue
            }
            guard satisfiesConstraint(argument, constraint) else {
                throw failure(
                    .typeMismatch,
                    at: at,
                    item: "type \(solver.describe(argument)) does not conform to \(constraint), which \(name)'s parameter \(parameter.name) requires",
                    alternative: "declare the type as \(constraint), or use a type argument that is"
                )
            }
        }
    }

    func satisfiesConstraint(_ type: TypeRef, _ constraint: String) -> Bool {
        switch constraint {
        case "Equatable": isEquatableStorage(type, hashable: false)
        case "Hashable": isEquatableStorage(type, hashable: true)
        case "Decodable": isDecodableArgument(type)
        case "Encodable": codingSchema(type, .encoding) != nil
        case "Codable": isDecodableArgument(type) && codingSchema(type, .encoding) != nil
        case "Identifiable": isIdentifiableArgument(type)
        default: conforms(type, to: constraint)
        }
    }

    private func isDecodableArgument(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .uuid, .date:
            return true
        case .array(let element), .optional(let element):
            return isDecodableArgument(element)
        case .sequence(.dictionary, _):
            guard let parts = dictionaryParts(type), solver.shallow(parts.key) == .string else { return false }
            return isDecodableArgument(parts.value)
        case .structure(let structure):
            return decodableStructDeclarations.contains { $0.0 === structure }
        case .enumeration(let enumeration):
            return decodableEnumDeclarations.contains { $0.0 === enumeration }
        default:
            return false
        }
    }

    private func isIdentifiableArgument(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure(let structure): identifiableStructs[ObjectIdentifier(structure)] != nil
        case .enumeration(let enumeration): identifiableEnums[ObjectIdentifier(enumeration)] != nil
        default: false
        }
    }

    func checkGenericSendableArguments() {
        let pending = genericSendableArguments
        genericSendableArguments = []
        for (argument, requirement, at) in pending where !isSendableArgument(argument) {
            report(
                .typeMismatch,
                at: at,
                item: "type \(solver.describe(argument)) does not conform to Sendable, which \(requirement) requires",
                alternative: "use a value type whose stored properties are Sendable"
            )
        }
    }
}
