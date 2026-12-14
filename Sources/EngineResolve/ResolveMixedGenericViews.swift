import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let mixedViewAlternative = "pass values whose types are known where the view is created, as in CardList(items: fruits) { fruit in Text(fruit.name) }"

final class MixedViewDeclaration {
    let syntax: DeclSyntax
    var archetype: TypeRef?
    var archetypeArguments: [String: TypeRef] = [:]

    init(syntax: DeclSyntax) {
        self.syntax = syntax
    }
}

struct LateViewSpecialization {
    let lookupKeys: [String]
    let types: [TypeRef]
}

private enum LiteralPolicy {
    case kept
    case defaulted
}

private struct ArgumentProbe {
    let parameter: Parameter
    let argument: CallArgument
}

extension Resolver {
    func noteAbort(since diagnosticCount: Int, at: Int32) {
        if diagnostics.count == diagnosticCount {
            silentAbortPositions.append(at)
        }
    }

    func reportSilentAborts() {
        guard diagnostics.isEmpty, let first = silentAbortPositions.min() else { return }
        report(.unsupportedSyntax, at: first, item: "code the engine could not resolve")
    }

    func isMixedViewClause(_ clause: GenericParameterClauseSyntax, of declaration: DeclSyntax) -> Bool {
        guard let node = declaration.as(StructDeclSyntax.self),
              node.inheritanceClause?.inheritedTypes.contains(where: { text(of: $0.type) == "View" }) == true else { return false }
        var hasView = false
        var hasData = false
        for parameter in clause.parameters {
            guard parameter.attributes.isEmpty, parameter.specifier == nil else { return false }
            let constraint = parameter.inheritedType.map { text(of: $0) }
            if constraint == "View" {
                hasView = true
            } else if constraint == nil || ["Decodable", "Hashable", "Equatable", "Identifiable", "Sendable"].contains(constraint ?? "") {
                hasData = true
            } else {
                return false
            }
        }
        return hasView && hasData
    }

    func recordMixedViewThunks(of name: String, identity: ObjectIdentifier, arguments: [String: TypeRef]) {
        guard let mixed = mixedViewDeclarations[name] else { return }
        var thunks: [String: StructDecl] = [:]
        for parameter in genericParameters(of: mixed.syntax) where parameter.constraint == "View" {
            if let argument = arguments[parameter.name], let thunk = erasedThunk(argument) {
                thunks[parameter.name] = thunk
            }
        }
        erasedViewParameters[identity] = thunks
    }

    func isMixedViewName(_ name: String) -> Bool {
        !mixedViewDeclarations.isEmpty && mixedViewDeclarations[name] != nil && !isHiddenTopLevelName(name) && lookup(name) == nil && visibleGlobalFunctions(name) == nil
    }

    func mixedViewInitializer(_ name: String, _ callArguments: CallArguments, at: Int32, build: (StructDecl) throws -> Expr) throws -> Expr {
        let (structure, resolvedArguments) = try mixedViewSpecialization(name, callArguments, at: at)
        let outer = preresolvedArguments
        preresolvedArguments.merge(resolvedArguments) { _, inner in inner }
        defer { preresolvedArguments = outer }
        return try build(structure)
    }

    func preresolvedArgument(_ syntax: ExprSyntax) -> Expr? {
        preresolvedArguments.isEmpty ? nil : preresolvedArguments[syntax.id]
    }

    private func mixedViewSpecialization(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> (StructDecl, [SyntaxIdentifier: Expr]) {
        guard let mixed = mixedViewDeclarations[name], let archetype = mixed.archetype,
              case .structure(let checked) = solver.shallow(archetype), let table = members[ObjectIdentifier(checked)] else {
            throw failure(.unsupportedType, at: at, item: "generic view \(name), whose declaration has errors")
        }
        try rejectMixedViewInsideItself(name, mixed, at: at)
        let candidates = table.initializers.filter { alignedArguments($0, callArguments) != nil }
        guard candidates.count == 1, let initializer = candidates.first, let aligned = alignedArguments(initializer, callArguments) else {
            throw failure(candidates.isEmpty ? .wrongArguments : .ambiguous, at: at, item: candidates.isEmpty ? "no initializer of \(name) accepts these arguments" : "\(name) has several initializers that accept these labels", alternative: candidates.isEmpty ? nil : "give each initializer of a generic view its own argument labels")
        }
        let dataParameters = genericParameters(of: mixed.syntax).filter { $0.constraint != "View" }
        let archetypeNames = Dictionary(dataParameters.compactMap { parameter in
            mixed.archetypeArguments[parameter.name].flatMap(nominalIdentity).map { ($0, parameter.name) }
        }, uniquingKeysWith: { first, _ in first })
        var bindings: [String: TypeRef] = [:]
        var resolvedArguments: [SyntaxIdentifier: Expr] = [:]
        let probes = aligned.filter { !$0.argument.value.is(ClosureExprSyntax.self) && mentionsArchetype($0.parameter.variable.type, archetypeNames) }
        for probe in probes where !archetypesBound(probe.parameter.variable.type, archetypeNames, bindings) {
            guard let resolved = try resolvedDataArgument(probe.argument.value, at: probe.argument.position) else { continue }
            resolvedArguments[probe.argument.value.id] = resolved.value
            try bindArchetypes(probe.parameter.variable.type, to: resolved.type, names: archetypeNames, bindings: &bindings, owner: name, at: probe.argument.position)
        }
        var arguments: [String: TypeRef] = [:]
        for parameter in dataParameters {
            guard let bound = bindings[parameter.name], let concrete = concreteType(bound, literals: .defaulted) else {
                throw failure(.unsupportedSyntax, at: at, item: "call to \(name) whose type \(parameter.name) cannot be inferred", alternative: mixedViewAlternative)
            }
            try rejectErasedContentAsData(concrete, of: parameter.name, in: name, at: at)
            arguments[parameter.name] = concrete
        }
        let ordered = genericParameters(of: mixed.syntax).map { arguments[$0.name] ?? mixed.archetypeArguments[$0.name] ?? .void }
        try checkConstraints(of: mixed.syntax, named: name, arguments: ordered, at: at)
        return (try lateViewSpecialization(name, mixed, data: arguments, at: at), resolvedArguments)
    }

    private func rejectErasedContentAsData(_ type: TypeRef, of parameter: String, in name: String, at: Int32) throws {
        guard let thunk = erasedThunk(inside: type) else { return }
        throw failure(.unsupportedType, at: at, item: "generic view content \(thunk.name) given as type \(parameter) of \(name)", alternative: "use the content only as a view in body, as in content() or content.padding()")
    }

    private func erasedThunk(inside type: TypeRef, depth: Int = 0) -> StructDecl? {
        guard depth < 16, !erasedThunks.isEmpty else { return nil }
        if let thunk = erasedThunk(type) { return thunk }
        switch solver.shallow(type) {
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return erasedThunk(inside: element, depth: depth + 1)
        case .function(let parameters, let result):
            return (parameters + [result]).lazy.compactMap { self.erasedThunk(inside: $0, depth: depth + 1) }.first
        default:
            return nil
        }
    }

    private func rejectMixedViewInsideItself(_ name: String, _ mixed: MixedViewDeclaration, at: Int32) throws {
        let insideItself = outerTypeChain(from: currentTypeContext()).contains { type in
            guard let identity = nominalIdentity(type) else { return false }
            return nominalDeclarations[identity]?.id == mixed.syntax.id
        }
        if insideItself {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) created inside its own declaration", alternative: "build the nested content in a separate view struct")
        }
    }

    private func alignedArguments(_ function: FunctionDecl, _ callArguments: CallArguments) -> [ArgumentProbe]? {
        var remaining = callArguments.items[...]
        var aligned: [ArgumentProbe] = []
        for parameter in function.parameters {
            if let argument = remaining.first, argumentMatches(argument, parameter) {
                remaining.removeFirst()
                aligned.append(ArgumentProbe(parameter: parameter, argument: argument))
            } else if parameter.defaultValue == nil {
                return nil
            }
        }
        return remaining.isEmpty ? aligned : nil
    }

    private func argumentMatches(_ argument: CallArgument, _ parameter: Parameter) -> Bool {
        if argument.isTrailingClosure, argument.label == nil {
            if case .function = solver.shallow(parameter.variable.type) { return true }
            return parameter.defaultValue == nil && !isErasedView(parameter.variable.type)
        }
        return argument.label == parameter.label
    }

    private func mentionsArchetype(_ type: TypeRef, _ names: [ObjectIdentifier: String], depth: Int = 0) -> Bool {
        guard depth < 16 else { return false }
        switch solver.shallow(type) {
        case .structure(let structure):
            return names[ObjectIdentifier(structure)] != nil
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return mentionsArchetype(element, names, depth: depth + 1)
        case .function(let parameters, let result):
            return parameters.contains { mentionsArchetype($0, names, depth: depth + 1) } || mentionsArchetype(result, names, depth: depth + 1)
        default:
            return false
        }
    }

    private func archetypesBound(_ type: TypeRef, _ names: [ObjectIdentifier: String], _ bindings: [String: TypeRef], depth: Int = 0) -> Bool {
        guard depth < 16 else { return true }
        switch solver.shallow(type) {
        case .structure(let structure):
            return names[ObjectIdentifier(structure)].map { name in bindings[name].map { !containsLiteralVariable($0) } ?? false } ?? true
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return archetypesBound(element, names, bindings, depth: depth + 1)
        case .function(let parameters, let result):
            return parameters.allSatisfy { archetypesBound($0, names, bindings, depth: depth + 1) } && archetypesBound(result, names, bindings, depth: depth + 1)
        default:
            return true
        }
    }

    private func resolvedDataArgument(_ syntax: ExprSyntax, at: Int32) throws -> (value: Expr, type: TypeRef)? {
        guard spendSpeculation() else {
            throw failure(.ambiguous, at: at, item: "call with arguments too complex to resolve")
        }
        let speculation = beginSpeculation()
        defer { endSpeculation() }
        let wasBuildingView = isBuildingView
        isBuildingView = false
        defer { isBuildingView = wasBuildingView }
        guard let value = try? expression(syntax), diagnostics.count == speculation.counts.diagnostics,
              let type = concreteType(value.type, literals: .kept) else {
            undo(speculation)
            return nil
        }
        return (value, type)
    }

    private func concreteType(_ type: TypeRef, literals: LiteralPolicy, depth: Int = 0) -> TypeRef? {
        guard depth < 16 else { return nil }
        if solver.isLiteralVariable(type) {
            switch literals {
            case .kept: return solver.shallow(type)
            case .defaulted: _ = solver.unify(type, solver.isIntegerLiteralVariable(type) ? .int : .double)
            }
        }
        switch solver.shallow(type) {
        case .variable:
            return nil
        case .array(let element):
            return concreteType(element, literals: literals, depth: depth + 1).map { .array($0) }
        case .optional(let wrapped):
            return concreteType(wrapped, literals: literals, depth: depth + 1).map { .optional($0) }
        case .stateBox(let value):
            return concreteType(value, literals: literals, depth: depth + 1).map { .stateBox($0) }
        case .sequence(let kind, let element):
            return concreteType(element, literals: literals, depth: depth + 1).map { .sequence(kind, $0) }
        case .function(let parameters, let result):
            let resolvedParameters = parameters.compactMap { concreteType($0, literals: literals, depth: depth + 1) }
            guard resolvedParameters.count == parameters.count, let resolvedResult = concreteType(result, literals: literals, depth: depth + 1) else { return nil }
            return .function(parameters: resolvedParameters, result: resolvedResult)
        case let other:
            return solver.isPoisoned(other) ? nil : other
        }
    }

    private func containsLiteralVariable(_ type: TypeRef, depth: Int = 0) -> Bool {
        guard depth < 16 else { return false }
        if solver.isLiteralVariable(type) { return true }
        switch solver.shallow(type) {
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return containsLiteralVariable(element, depth: depth + 1)
        case .function(let parameters, let result):
            return parameters.contains { containsLiteralVariable($0, depth: depth + 1) } || containsLiteralVariable(result, depth: depth + 1)
        default:
            return false
        }
    }

    private func bindArchetypes(_ pattern: TypeRef, to actual: TypeRef, names: [ObjectIdentifier: String], bindings: inout [String: TypeRef], owner: String, at: Int32, depth: Int = 0) throws {
        guard depth < 16 else { return }
        let mismatch = { self.failure(.typeMismatch, at: at, item: "argument of type \(self.solver.describe(actual)) for a parameter of type \(self.solver.describe(pattern)) of \(owner)") }
        switch (solver.shallow(pattern), actual) {
        case (.structure(let structure), _) where names[ObjectIdentifier(structure)] != nil:
            guard let name = names[ObjectIdentifier(structure)] else { return }
            if case .stateBox = actual { throw mismatch() }
            if let existing = bindings[name] {
                if literalWidensToOptional(existing, actual) {
                    bindings[name] = actual
                    return
                }
                let agrees = containsLiteralVariable(existing) || containsLiteralVariable(actual)
                    ? solver.unify(existing, actual)
                    : specializationKey(existing) == specializationKey(actual)
                guard agrees else {
                    throw failure(.typeMismatch, at: at, item: "conflicting types \(solver.describe(existing)) and \(solver.describe(actual)) for \(name) in a call to \(owner)")
                }
                if !containsLiteralVariable(actual) { bindings[name] = actual }
                return
            }
            bindings[name] = actual
        case (.array(let element), .array(let given)):
            try bindArchetypes(element, to: given, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        case (.optional(let wrapped), .optional(let given)):
            try bindArchetypes(wrapped, to: given, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        case (.optional(let wrapped), _):
            try bindArchetypes(wrapped, to: actual, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        case (.stateBox(let value), .stateBox(let given)):
            try bindArchetypes(value, to: given, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        case (.sequence(let kind, let element), .sequence(let givenKind, let given)) where kind == givenKind:
            try bindArchetypes(element, to: given, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        case (.function(let parameters, let result), .function(let givenParameters, let givenResult)) where parameters.count == givenParameters.count:
            for (parameter, given) in zip(parameters, givenParameters) {
                try bindArchetypes(parameter, to: given, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
            }
            try bindArchetypes(result, to: givenResult, names: names, bindings: &bindings, owner: owner, at: at, depth: depth + 1)
        default:
            if mentionsArchetype(pattern, names) { throw mismatch() }
        }
    }

    private func literalWidensToOptional(_ literal: TypeRef, _ actual: TypeRef) -> Bool {
        guard solver.isLiteralVariable(literal), case .optional(let wrapped) = solver.shallow(actual), !containsLiteralVariable(wrapped) else { return false }
        return solver.unify(literal, wrapped)
    }

    private func lateViewSpecialization(_ name: String, _ mixed: MixedViewDeclaration, data: [String: TypeRef], at: Int32) throws -> StructDecl {
        let parameters = genericParameters(of: mixed.syntax)
        let lookupKey = "\(name)<\(parameters.map { $0.constraint == "View" ? $0.name : specializationKey(data[$0.name] ?? .void) }.joined(separator: ", "))>"
        if case .structure(let existing)? = specializationsByKey[lookupKey] { return existing }
        let arguments = parameters.map { parameter -> TypeRef in
            parameter.constraint == "View" ? .structure(makeErasedThunk(named: parameter.name)) : data[parameter.name] ?? .void
        }
        let keysBefore = Set(specializationsByKey.keys)
        let wasAccepting = acceptsNewSpecializations
        let outerDepth = specializationDepth
        acceptsNewSpecializations = true
        specializationDepth = 0
        defer {
            acceptsNewSpecializations = wasAccepting
            specializationDepth = outerDepth
        }
        specializationLimitReached = false
        let made = try specialization(of: name, arguments: arguments, at: at)
        let newKeys = specializationsByKey.keys.filter { !keysBefore.contains($0) }.sorted()
        let newTypes = newKeys.compactMap { specializationsByKey[$0] }
        lateViewSpecializations.append(LateViewSpecialization(lookupKeys: newKeys, types: newTypes))
        let pendingBefore = pendingFieldDefaults.count
        for type in newTypes {
            guard let identity = nominalIdentity(type), let declaration = nominalDeclarations[identity] else { continue }
            withFileContext(fileIndex(of: declaration)) { shapeNominal(declaration, as: type) }
        }
        for type in newTypes {
            guard let identity = nominalIdentity(type), let declaration = nominalDeclarations[identity] else { continue }
            withFileContext(fileIndex(of: declaration)) { declareNominalMembers(declaration, as: type) }
        }
        resolveLateFieldDefaults(since: pendingBefore)
        guard case .structure(let structure) = made else { throw ResolveAbort() }
        return structure
    }

    private func resolveLateFieldDefaults(since pendingBefore: Int) {
        guard pendingFieldDefaults.count > pendingBefore else { return }
        let added = Array(pendingFieldDefaults[pendingBefore...])
        pendingFieldDefaults.removeSubrange(pendingBefore...)
        let outerChecks = deferredChecks
        let outerFunction = currentFunction
        let outerFieldDefaultOwner = fieldDefaultOwner
        let outerDefaultValuePosition = defaultValuePosition
        let wasBuildingView = isBuildingView
        deferredChecks = []
        currentFunction = main
        isBuildingView = false
        resolveFieldDefaults(added)
        deferredChecks = outerChecks
        currentFunction = outerFunction
        fieldDefaultOwner = outerFieldDefaultOwner
        defaultValuePosition = outerDefaultValuePosition
        isBuildingView = wasBuildingView
    }

    func forgetLateViewSpecializations(after count: Int) {
        let forgotten = Set(lateViewSpecializations[count...].flatMap(\.types).compactMap(nominalIdentity))
        allStructs.removeAll { forgotten.contains(ObjectIdentifier($0)) }
        allEnums.removeAll { forgotten.contains(ObjectIdentifier($0)) }
        for identity in forgotten {
            members[identity] = nil
            equatableDeclarations[identity] = nil
        }
        for late in lateViewSpecializations[count...] {
            discardedNominalTypes += late.types
            for key in late.lookupKeys {
                specializationsByKey[key] = nil
                structs[key] = nil
                enums[key] = nil
            }
            for type in late.types {
                guard let identity = nominalIdentity(type) else { continue }
                specializationKeys[identity] = nil
                specializationParameters[identity] = nil
                viewStructs[identity] = nil
                nominalTypesBySyntax = nominalTypesBySyntax.filter { $0.value != type }
                for (syntax, types) in specializationsBySyntax {
                    specializationsBySyntax[syntax] = types.filter { $0 != type }
                }
            }
        }
        lateViewSpecializations.removeSubrange(count...)
    }
}
