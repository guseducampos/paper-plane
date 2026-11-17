import EngineDiagnostics
import EngineIR
import SwiftSyntax

let maximumGenericSpecializations = 64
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
        guard let clause = parts.clause, parts.whereClause == nil, isSupportedGenericClause(clause), genericDeclarations[parts.name] == nil else { return false }
        genericDeclarations[parts.name] = declaration
        return true
    }

    private func isSupportedGenericClause(_ clause: GenericParameterClauseSyntax) -> Bool {
        clause.parameters.allSatisfy { parameter in
            guard parameter.attributes.isEmpty, parameter.specifier == nil else { return false }
            guard let constraint = parameter.inheritedType else { return true }
            return allowedGenericConstraints.contains(text(of: constraint))
        }
    }

    private func genericParameterNames(of declaration: DeclSyntax) -> [String] {
        let clause = declaration.as(StructDeclSyntax.self)?.genericParameterClause ?? declaration.as(EnumDeclSyntax.self)?.genericParameterClause
        return clause?.parameters.map(\.name.text) ?? []
    }

    func substitutedGenericParameter(_ name: String) -> TypeRef? {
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
        let arguments = try clause.arguments.map { argument -> TypeRef in
            guard case .type(let type) = argument.argument else {
                throw failure(.unsupportedType, at: at, item: "generic argument \(text(of: argument))")
            }
            return try resolveType(type)
        }
        return try specialization(of: name, arguments: arguments, at: at)
    }

    private func specialization(of name: String, arguments: [TypeRef], at: Int32) throws -> TypeRef {
        let key = "\(name)<\(arguments.map { solver.describe($0) }.joined(separator: ", "))>"
        if let existing = specializationsByKey[key] { return existing }
        guard let declaration = genericDeclarations[name] else {
            throw failure(.unsupportedType, at: at, item: "type \(key)")
        }
        let parameters = genericParameterNames(of: declaration)
        guard parameters.count == arguments.count else {
            throw failure(.wrongArguments, at: at, item: "\(key) needs \(parameters.count) type argument\(parameters.count == 1 ? "" : "s")")
        }
        guard acceptsNewSpecializations else {
            throw failure(.unsupportedType, at: at, item: "type \(key), which is only formed while the program runs", alternative: "write \(key) in a type annotation or a call such as \(key)(...)")
        }
        guard specializationDepth < maximumSpecializationNesting else {
            specializationLimitReached = true
            throw failure(.unsupportedType, at: position(of: declaration), item: "generic type \(name), which uses itself with other type arguments", alternative: "use \(name) only with the type arguments the program writes")
        }
        guard specializationsByKey.count < maximumGenericSpecializations else {
            specializationLimitReached = true
            throw failure(.unsupportedSyntax, at: at, item: "more than \(maximumGenericSpecializations) uses of generic types with different type arguments", alternative: "use fewer combinations of type arguments")
        }
        guard let type = declareNominal(declaration, named: key, outer: nil, declaredTypes: declaredTypeNames, generics: false),
              let identity = nominalIdentity(type) else { throw ResolveAbort() }
        specializationsByKey[key] = type
        setPrintedName("\(name)<\(arguments.map { solver.runtimeName($0) }.joined(separator: ", "))>", of: type)
        specializationsBySyntax[declaration.id, default: []].append(type)
        specializationParameters[identity] = Dictionary(zip(parameters, arguments), uniquingKeysWith: { first, _ in first })
        specializationDepth += 1
        defer { specializationDepth -= 1 }
        withDeclarationContext(type) {
            specializeUses(in: Syntax(declaration))
        }
        return type
    }

    private func setPrintedName(_ name: String, of type: TypeRef) {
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
        for item in tree.statements {
            if case .decl(let declaration) = item.item, isGenericDeclaration(declaration) { continue }
            specializeUses(in: Syntax(item))
        }
    }

    private func isGenericDeclaration(_ declaration: DeclSyntax) -> Bool {
        genericDeclarations.values.contains { $0.id == declaration.id }
    }

    private func specializeUses(in root: Syntax) {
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
        var current = node.parent
        while let candidate = current, candidate.id != root.id {
            if let declaration = candidate.as(DeclSyntax.self), let type = nominalTypesBySyntax[declaration.id], !isGenericDeclaration(declaration) {
                return type
            }
            current = candidate.parent
        }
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
