import EngineDiagnostics
import EngineIR
import SwiftSyntax

let maximumGenericFunctionSpecializations = 64
let maximumPlaceholderFunctionSpecializations = 512
let standardLibraryFunctionNames: Set<String> = [
    "print", "debugPrint", "dump", "abs", "min", "max", "sqrt", "floor", "ceil", "round", "sin", "cos", "tan", "pow", "exp", "log",
    "zip", "stride", "swap", "repeatElement", "sequence", "type", "withAnimation", "withTransaction", "precondition", "assert",
    "assertionFailure", "preconditionFailure", "fatalError", "numericCast", "unsafeBitCast", "unsafeDowncast", "readLine",
    "withExtendedLifetime", "withUnsafePointer", "withUnsafeMutablePointer", "withUnsafeBytes", "withUnsafeMutableBytes",
    "withUnsafeTemporaryAllocation", "withoutActuallyEscaping", "isKnownUniquelyReferenced", "transcode", "getVaList",
    "withVaList", "withObservationTracking", "withTaskGroup", "withThrowingTaskGroup", "withCheckedContinuation",
    "withCheckedThrowingContinuation", "withUnsafeContinuation", "withUnsafeThrowingContinuation", "withTaskCancellationHandler",
    "withDependencies", "exp2", "exp10", "expm1", "log2", "log10", "log1p", "logb", "ilogb", "cbrt", "hypot", "asin", "acos",
    "atan", "atan2", "sinh", "cosh", "tanh", "asinh", "acosh", "atanh", "sinpi", "cospi", "tanpi", "fabs", "fmod", "remainder",
    "remquo", "trunc", "nearbyint", "rint", "lrint", "llrint", "lround", "llround", "fmin", "fmax", "fdim", "fma", "copysign",
    "nextafter", "nexttoward", "erf", "erfc", "tgamma", "lgamma", "ldexp", "frexp", "modf", "scalbn", "scalbln", "nan",
    "signbit", "isnan", "isinf", "isfinite", "isnormal", "fpclassify", "drand48", "arc4random", "arc4random_uniform",
    "random", "srandom", "rand", "srand", "time", "sleep", "usleep", "exit", "abort", "getenv", "strlen", "memcpy", "memset",
    "NSLog", "NSStringFromClass", "NSClassFromString", "NSMakeRange", "NSLocalizedString", "NSTemporaryDirectory",
    "NSHomeDirectory", "NSUserName", "NSFullUserName", "CGPointMake", "CGSizeMake", "CGRectMake",
]
private let allowedFunctionConstraints: Set<String> = ["Decodable", "Encodable", "Codable", "Hashable", "Equatable", "Identifiable", "Sendable"]
private let genericFunctionAlternative = "give each generic parameter no constraint or one of Decodable, Encodable, Codable, Hashable, Equatable, Identifiable and Sendable, with no where clause"

final class GenericFunctionTemplate {
    let node: FunctionDeclSyntax
    let owner: TypeRef?
    let parameters: [(name: String, constraint: String?)]
    let viewParameterNames: Set<String>
    let returnsView: Bool
    var specializations: [String: FunctionDecl] = [:]

    init(node: FunctionDeclSyntax, owner: TypeRef?, parameters: [(name: String, constraint: String?)], returnsView: Bool) {
        self.node = node
        self.owner = owner
        self.parameters = parameters
        self.returnsView = returnsView
        viewParameterNames = Set(parameters.filter { $0.constraint == "View" }.map(\.name))
    }

    var name: String { node.name.text }

    var parameterNames: Set<String> { Set(parameters.map(\.name)) }

    var inferredParameters: [(name: String, constraint: String?)] { parameters.filter { !viewParameterNames.contains($0.name) } }

    var inferredParameterNames: Set<String> { parameterNames.subtracting(viewParameterNames) }
}

private struct AlignedArgument {
    let parameter: FunctionParameterSyntax
    let argument: CallArgument?
}

extension Resolver {
    private func ownerGenericParameterNames(_ owner: TypeRef?) -> Set<String> {
        guard let owner, let identity = nominalIdentity(solver.shallow(owner)), let parameters = specializationParameters[identity] else { return [] }
        return Set(parameters.keys)
    }

    func recordGenericFunction(_ node: FunctionDeclSyntax, owner: TypeRef?, isStatic: Bool) {
        let at = position(of: node)
        guard let clause = node.genericParameterClause else { return }
        if let whereClause = node.genericWhereClause {
            report(.unsupportedSyntax, at: position(of: whereClause), item: "where clause on a generic function", alternative: genericFunctionAlternative)
            return
        }
        if isStatic {
            report(.unsupportedSyntax, at: at, item: "static generic function", alternative: "make it an instance method or a top-level function")
            return
        }
        let returnsView = node.signature.returnClause.map({ isViewHelper($0.type, owner: owner) }) == true
        if returnsView, !isViewStruct(owner) {
            report(.unsupportedSyntax, at: at, item: "generic function that returns a view outside a view struct", alternative: "make it a method of a view struct, or use a view struct")
            return
        }
        var parameters: [(name: String, constraint: String?)] = []
        for parameter in clause.parameters {
            let constraint = parameter.inheritedType.map { text(of: $0) }
            let isAllowed = constraint.map { allowedFunctionConstraints.contains($0) || (returnsView && $0 == "View") || visibleProgramProtocol($0) != nil } ?? true
            guard parameter.attributes.isEmpty, parameter.specifier == nil, isAllowed else {
                report(.unsupportedSyntax, at: position(of: parameter), item: "generic parameter \(text(of: parameter))", alternative: genericFunctionAlternative)
                return
            }
            if parameters.contains(where: { $0.name == parameter.name.text }) {
                report(.ambiguous, at: position(of: parameter), item: "invalid redeclaration of '\(parameter.name.text)'")
                return
            }
            if declaredTypeNames.contains(parameter.name.text) {
                report(.unsupportedSyntax, at: position(of: parameter), item: "generic parameter \(parameter.name.text) of \(node.name.text), named like a type the program declares", alternative: "rename the generic parameter or the type")
                return
            }
            if ownerGenericParameterNames(owner).contains(parameter.name.text) {
                report(.unsupportedSyntax, at: position(of: parameter), item: "generic parameter '\(parameter.name.text)' shadows generic parameter from outer scope with the same name", alternative: "rename the method's generic parameter")
                return
            }
            parameters.append((parameter.name.text, constraint))
        }
        for parameter in node.signature.parameterClause.parameters where mentionsGenericName(parameter.type, Set(parameters.map(\.name))) {
            if (parameter.type.is(AttributedTypeSyntax.self) && !isEscapingClosureType(parameter.type)) || parameter.defaultValue != nil {
                report(.unsupportedSyntax, at: position(of: parameter), item: "parameter \(parameter.firstName.text): \(text(of: parameter.type)) of a generic function", alternative: "pass a value of the generic type without inout or a default")
                return
            }
        }
        let template = GenericFunctionTemplate(node: node, owner: owner, parameters: parameters, returnsView: returnsView)
        if let owner, let table = membersTable(of: owner) {
            if table.methods[template.name] != nil || table.genericMethods[template.name] != nil {
                report(.unsupportedSyntax, at: at, item: "generic method \(template.name) beside another method of that name", alternative: "give the generic method its own name")
                return
            }
            table.genericMethods[template.name] = template
        } else if owner == nil {
            if standardLibraryFunctionNames.contains(template.name) {
                report(.unsupportedSyntax, at: at, item: "generic function \(template.name), named like a standard library function that Swift may choose instead", alternative: "give the generic function its own name")
                return
            }
            if globalFunctions[template.name] != nil || genericGlobalFunctions[template.name] != nil {
                report(.unsupportedSyntax, at: at, item: "generic function \(template.name) beside another function of that name", alternative: "give the generic function its own name")
                return
            }
            genericGlobalFunctions[template.name] = template
        }
        let archetypes = Dictionary(parameters.map { parameter -> (String, TypeRef) in
            if template.viewParameterNames.contains(parameter.name) { return (parameter.name, .structure(makeErasedThunk(named: parameter.name))) }
            return (parameter.name, archetype(named: parameter.name, constraint: parameter.constraint, at: at))
        }, uniquingKeysWith: { first, _ in first })
        declareFunction(node, owner: owner, substitutions: archetypes)
    }

    func rejectMethodBesideGenericMethod(_ name: String, owner: TypeRef?, at: Int32) {
        let exists = owner.flatMap { membersTable(of: $0)?.genericMethods[name] } ?? (owner == nil ? genericGlobalFunctions[name] : nil)
        if exists != nil {
            report(.unsupportedSyntax, at: at, item: "function \(name) beside a generic function of that name", alternative: "give the generic function its own name")
        }
    }

    func substitutedFunctionParameter(_ name: String) -> TypeRef? {
        functionSubstitutions[name]
    }

    func withFunctionSubstitutions<Result>(_ substitutions: [String: TypeRef]?, _ body: () throws -> Result) rethrows -> Result {
        guard let substitutions else { return try body() }
        let outer = functionSubstitutions
        functionSubstitutions = outer.merging(substitutions) { _, inner in inner }
        defer { functionSubstitutions = outer }
        return try body()
    }

    func isSkippedMetatypeParameter(_ parameter: FunctionParameterSyntax, substitutions: [String: TypeRef]?) -> Bool {
        guard let substitutions, let name = metatypeParameterName(parameter.type) else { return false }
        return substitutions[name] != nil
    }

    private func metatypeParameterName(_ type: TypeSyntax) -> String? {
        guard let metatype = type.as(MetatypeTypeSyntax.self), metatype.metatypeSpecifier.tokenKind == .keyword(.Type),
              let base = metatype.baseType.as(IdentifierTypeSyntax.self), base.genericArgumentClause == nil else { return nil }
        return base.name.text
    }

    private func mentionsGenericName(_ type: TypeSyntax, _ names: Set<String>) -> Bool {
        final class Finder: SyntaxVisitor {
            let names: Set<String>
            var found = false
            init(names: Set<String>) {
                self.names = names
                super.init(viewMode: .sourceAccurate)
            }
            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if names.contains(node.name.text) { found = true }
                return .visitChildren
            }
        }
        let finder = Finder(names: names)
        finder.walk(type)
        return finder.found
    }

    func genericMethodCall(_ template: GenericFunctionTemplate, base: Expr, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr {
        let (function, values) = try specializedCall(template, callArguments, expected: expected, at: at)
        try requireAccess(
            isPrivate: function.isPrivate,
            isPublic: function.isPublic,
            declaredIn: hasPackageModules ? functionFile[ObjectIdentifier(function)] : nil,
            in: base.type,
            template.name,
            at: at
        )
        if function.isMutating {
            try requireMutable(base, at: at, item: "\(template.name) on an immutable value")
            return Expr(.mutatingCall(function, target: base, values), type: function.result, position: at)
        }
        return Expr(.call(function, [base] + values), type: function.result, position: at)
    }

    func genericGlobalCall(_ template: GenericFunctionTemplate, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr {
        let (function, values) = try specializedCall(template, callArguments, expected: expected, at: at)
        return Expr(.call(function, values), type: function.result, position: at)
    }

    private func specializedCall(_ template: GenericFunctionTemplate, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> (FunctionDecl, [Expr]) {
        let aligned = try align(template, callArguments, at: at)
        let names = template.inferredParameterNames
        var bindings: [String: TypeRef] = [:]
        for item in aligned {
            guard let name = metatypeParameterName(item.parameter.type), names.contains(name) else { continue }
            guard let argument = item.argument, let member = argument.value.as(MemberAccessExprSyntax.self),
                  member.declName.baseName.text == "self", let typeBase = member.base else {
                throw failure(.unsupportedSyntax, at: item.argument?.position ?? at, item: "argument for \(name).Type in a call to \(template.name)", alternative: "pass the type followed by .self, as in \(template.name)(Story.self, ...)")
            }
            try bind(name, to: try typeOfTypeExpression(typeBase), in: &bindings, template, at: argument.position)
        }
        var resolved: [Int: Expr] = [:]
        for (index, item) in aligned.enumerated() {
            guard metatypeParameterName(item.parameter.type).map({ names.contains($0) }) != true,
                  mentionsGenericName(item.parameter.type, names), let argument = item.argument,
                  !argument.value.is(ClosureExprSyntax.self) else { continue }
            let expectation = try? withFunctionSubstitutions(bindings) { try fullySubstituted(item.parameter.type, names: names, bindings: bindings) }
            let annotated = (expectation ?? nil) == nil ? literalTypeFromAnnotatedResult(template, parameterType: item.parameter.type, argument: argument.value, expected: expected) : nil
            var value = try expression(argument.value, expected: expectation ?? annotated)
            if let annotated {
                value = try coerce(value, to: annotated, syntax: argument.value)
            }
            settleLiteralBase(value)
            try match(item.parameter.type, value.type, names: names, bindings: &bindings, template, at: argument.position)
            resolved[index] = value
        }
        if let returnType = template.node.signature.returnClause?.type, let expected, bindings.count < names.count, mentionsGenericName(returnType, names) {
            try match(returnType, expected, names: names, bindings: &bindings, template, at: at)
        }
        for parameter in template.inferredParameters where bindings[parameter.name] == nil {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "call to \(template.name) whose type \(parameter.name) cannot be inferred",
                alternative: "annotate the result, as in let value: Story = \(template.name)(...), or pass a value of that type"
            )
        }
        for parameter in template.inferredParameters {
            guard let constraint = parameter.constraint, let argument = bindings[parameter.name] else { continue }
            if constraint == "Sendable" {
                genericSendableArguments.append((argument, "\(template.name)'s parameter \(parameter.name)", at))
            } else if !satisfiesConstraint(argument, constraint) {
                throw failure(
                    .typeMismatch,
                    at: at,
                    item: "type \(solver.describe(argument)) does not conform to \(constraint), which \(template.name)'s parameter \(parameter.name) requires",
                    alternative: "declare the type as \(constraint), or pass a value of a type that is"
                )
            }
        }
        let function = try specialization(of: template, bindings: bindings, at: at)
        var values: [Expr] = []
        var kept = function.parameters.makeIterator()
        for (index, item) in aligned.enumerated() {
            if let name = metatypeParameterName(item.parameter.type), names.contains(name) { continue }
            guard let parameter = kept.next() else { throw ResolveAbort() }
            let type = parameter.variable.type
            guard let argument = item.argument else {
                guard let defaultValue = parameter.defaultValue else { throw ResolveAbort() }
                values.append(Expr(.defaultArgument(defaultValue), type: type, position: at))
                continue
            }
            let isBuilder = viewBuilderParameters.contains(ObjectIdentifier(parameter.variable))
            if resolved[index] == nil, let erased = try erasedArgument(argument.value, type: type, isBuilder: isBuilder, callee: function, escapes: escapes(parameter)) {
                values.append(erased)
                continue
            }
            let value = try resolved[index] ?? (escapes(parameter) ? escapingArgument(argument.value, expected: type) : expression(argument.value, expected: type))
            if !nonEscapingParameters.contains(ObjectIdentifier(parameter.variable)) {
                try rejectEscapingNonEscapingParameter(value, at: argument.position, into: "an escaping parameter of \(template.name)")
            }
            values.append(try coerce(value, to: type, syntax: argument.value))
        }
        try checkErasedInference(function, at: at)
        return (function, values)
    }

    private func align(_ template: GenericFunctionTemplate, _ callArguments: CallArguments, at: Int32) throws -> [AlignedArgument] {
        var remaining = callArguments.items[...]
        var aligned: [AlignedArgument] = []
        for parameter in template.node.signature.parameterClause.parameters {
            let label: String? = parameter.firstName.tokenKind == .wildcard ? nil : parameter.firstName.text
            if let argument = remaining.first, argument.label == label || (argument.isTrailingClosure && argument.label == nil && isClosureTypeSyntax(parameter.type)) {
                remaining.removeFirst()
                aligned.append(AlignedArgument(parameter: parameter, argument: argument))
            } else if parameter.defaultValue != nil {
                aligned.append(AlignedArgument(parameter: parameter, argument: nil))
            } else {
                throw failure(.wrongArguments, at: remaining.first?.position ?? at, item: "missing argument \(label.map { "\($0):" } ?? "for parameter") in call to \(template.name)")
            }
        }
        if let extra = remaining.first {
            throw failure(.wrongArguments, at: extra.position, item: "extra argument in call to \(template.name)")
        }
        return aligned
    }

    private func literalTypeFromAnnotatedResult(_ template: GenericFunctionTemplate, parameterType: TypeSyntax, argument: ExprSyntax, expected: TypeRef?) -> TypeRef? {
        guard let expected, let parameterName = bareGenericName(parameterType, template),
              let returnType = template.node.signature.returnClause?.type, bareGenericName(returnType, template) == parameterName else { return nil }
        let concrete = solver.shallow(expected)
        return literalAccepts(argument.kind, concrete) ? concrete : nil
    }

    private func literalAccepts(_ kind: SyntaxKind, _ type: TypeRef) -> Bool {
        switch (kind, solver.shallow(type)) {
        case (.integerLiteralExpr, .int), (.integerLiteralExpr, .double), (.floatLiteralExpr, .double), (.stringLiteralExpr, .string), (.booleanLiteralExpr, .bool):
            true
        case (_, .optional(let wrapped)):
            literalAccepts(kind, wrapped)
        default:
            false
        }
    }

    private func bareGenericName(_ type: TypeSyntax, _ template: GenericFunctionTemplate) -> String? {
        guard let identifier = type.as(IdentifierTypeSyntax.self), identifier.genericArgumentClause == nil,
              template.parameterNames.contains(identifier.name.text) else { return nil }
        return identifier.name.text
    }

    private func fullySubstituted(_ type: TypeSyntax, names: Set<String>, bindings: [String: TypeRef]) throws -> TypeRef? {
        guard names.allSatisfy({ !mentionsGenericName(type, [$0]) || bindings[$0] != nil }) else { return nil }
        return try resolveType(type)
    }

    private func bind(_ name: String, to type: TypeRef, in bindings: inout [String: TypeRef], _ template: GenericFunctionTemplate, at: Int32) throws {
        settleLiterals(in: type)
        let concrete = solver.shallow(type)
        if solver.isUnresolved(concrete) || solver.isPoisoned(concrete) {
            throw failure(.unsupportedSyntax, at: at, item: "call to \(template.name) whose type \(name) cannot be inferred from this argument", alternative: "give the argument a type annotation, or annotate the result")
        }
        if let existing = bindings[name] {
            guard solver.shallow(existing) == concrete else {
                throw failure(.typeMismatch, at: at, item: "conflicting types \(solver.describe(existing)) and \(solver.describe(concrete)) for \(name) in a call to \(template.name)")
            }
            return
        }
        bindings[name] = concrete
    }

    private func settleLiterals(in type: TypeRef, depth: Int = 0) {
        guard depth < 16 else { return }
        if solver.isLiteralVariable(type) {
            _ = solver.unify(type, solver.isIntegerLiteralVariable(type) ? .int : .double)
            return
        }
        switch solver.shallow(type) {
        case .array(let element), .optional(let element), .sequence(_, let element):
            settleLiterals(in: element, depth: depth + 1)
        case .structure(let pair) where solver.keyValuePairs.contains(ObjectIdentifier(pair)):
            pair.fields.forEach { settleLiterals(in: $0.type, depth: depth + 1) }
        default:
            break
        }
    }

    private func match(_ pattern: TypeSyntax, _ type: TypeRef, names: Set<String>, bindings: inout [String: TypeRef], _ template: GenericFunctionTemplate, at: Int32) throws {
        guard mentionsGenericName(pattern, names) else { return }
        let actual = solver.shallow(type)
        let mismatch = { self.failure(.typeMismatch, at: at, item: "argument of type \(self.solver.describe(type)) for parameter of type \(self.text(of: pattern)) in a call to \(template.name)") }
        switch pattern.as(TypeSyntaxEnum.self) {
        case .identifierType(let node) where node.genericArgumentClause == nil && names.contains(node.name.text):
            try bind(node.name.text, to: actual, in: &bindings, template, at: at)
        case .arrayType(let node):
            guard case .array(let element) = actual else { throw mismatch() }
            try match(node.element, element, names: names, bindings: &bindings, template, at: at)
        case .optionalType(let node):
            if case .optional(let wrapped) = actual {
                try match(node.wrappedType, wrapped, names: names, bindings: &bindings, template, at: at)
            } else {
                try match(node.wrappedType, actual, names: names, bindings: &bindings, template, at: at)
            }
        case .dictionaryType(let node):
            guard let parts = dictionaryParts(actual) else { throw mismatch() }
            try match(node.key, parts.key, names: names, bindings: &bindings, template, at: at)
            try match(node.value, parts.value, names: names, bindings: &bindings, template, at: at)
        case .identifierType(let node):
            guard let clause = node.genericArgumentClause, let declaration = genericDeclarations[node.name.text],
                  let identity = nominalIdentity(actual), let parameters = specializationParameters[identity],
                  specializationsBySyntax[declaration.id]?.contains(actual) == true else { throw mismatch() }
            let order = (declaration.as(StructDeclSyntax.self)?.genericParameterClause ?? declaration.as(EnumDeclSyntax.self)?.genericParameterClause)?.parameters.map(\.name.text) ?? []
            for (argument, parameterName) in zip(clause.arguments, order) {
                guard case .type(let argumentType) = argument.argument, let bound = parameters[parameterName] else { throw mismatch() }
                try match(argumentType, bound, names: names, bindings: &bindings, template, at: at)
            }
        default:
            throw failure(.unsupportedType, at: at, item: "parameter type \(text(of: pattern)) in a generic function", alternative: "use the generic type directly, in an array, an optional or a dictionary")
        }
    }

    private func specialization(of template: GenericFunctionTemplate, bindings: [String: TypeRef], at: Int32) throws -> FunctionDecl {
        let key = template.parameters.map { specializationKey(bindings[$0.name] ?? .void) }.joined(separator: ", ")
        if let existing = template.specializations[key] { return existing }
        let isPlaceholderCheck = key.contains(archetypeKeyMarker)
        guard isPlaceholderCheck || genericFunctionSpecializationCount < maximumGenericFunctionSpecializations else {
            throw failure(.unsupportedSyntax, at: at, item: "more than \(maximumGenericFunctionSpecializations) uses of generic functions with different types", alternative: "use fewer combinations of types")
        }
        guard placeholderFunctionSpecializationCount < maximumPlaceholderFunctionSpecializations else {
            throw failure(.unsupportedSyntax, at: at, item: "more than \(maximumPlaceholderFunctionSpecializations) generic function bodies checked for their placeholders", alternative: "call fewer generic functions from inside generic functions")
        }
        let viewThunks = template.viewParameterNames.sorted().map { ($0, makeErasedThunk(named: $0)) }
        let substitutions = bindings.merging(viewThunks.map { ($0.0, TypeRef.structure($0.1)) }) { _, view in view }
        let declared = withFileContext(fileIndex(of: template.node)) {
            withDeclarationContext(template.owner) { declareFunction(template.node, owner: template.owner, substitutions: substitutions) }
        }
        guard let function = declared else {
            throw ResolveAbort()
        }
        recordErasedCallee(function, infers: viewThunks.map(\.1))
        if isPlaceholderCheck {
            placeholderFunctionSpecializationCount += 1
        } else {
            genericFunctionSpecializationCount += 1
        }
        template.specializations[key] = function
        functionSpecializationKeys[ObjectIdentifier(function)] = (template, key)
        return function
    }
}

extension Resolver {
    private func isEscapingClosureType(_ type: TypeSyntax) -> Bool {
        guard let attributed = type.as(AttributedTypeSyntax.self) else { return false }
        return attributed.specifiers.isEmpty && text(of: attributed.attributes) == "@escaping" && attributed.baseType.is(FunctionTypeSyntax.self)
    }

    private func isClosureTypeSyntax(_ type: TypeSyntax) -> Bool {
        if let attributed = type.as(AttributedTypeSyntax.self) { return isClosureTypeSyntax(attributed.baseType) }
        return type.is(FunctionTypeSyntax.self)
    }

    func isViewStruct(_ owner: TypeRef?) -> Bool {
        guard let owner, case .structure(let structure) = solver.shallow(owner) else { return false }
        return viewStructs[ObjectIdentifier(structure)] != nil
    }
}
