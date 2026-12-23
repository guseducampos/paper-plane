import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let anyErrorTypeName = "any Error"
let cancellationErrorName = "CancellationError"
private let errorHandlingAlternative = "wrap it in do { ... } catch { ... }, or use try?"

enum ErrorContextKind {
    case marker
    case optional
    case forced
    case caught(exhaustive: Bool)
}

struct ErrorContext {
    let function: FunctionDecl
    let kind: ErrorContextKind
}

struct ErrorRegisters {
    let flag: Variable
    let value: Variable
}

struct LocalizedDescriptionUse {
    let types: [TypeRef]
    let position: Int32
    let existential: ExistentialDescriptionUse?
}

enum MemberWitness {
    case computed(FunctionDecl)
    case stored(Int, StructField)

    var type: TypeRef {
        switch self {
        case .computed(let getter): getter.result
        case .stored(_, let field): field.type
        }
    }
}

struct ErrorCodeFunction {
    let enumeration: EnumDecl
    let function: FunctionDecl
}

struct ExistentialDescriptionUse {
    let placeholder: Expr
    let base: Expr
    let owner: FunctionDecl
}

extension Resolver {
    var anyError: EnumDecl {
        if let anyErrorDeclaration { return anyErrorDeclaration }
        let declaration = EnumDecl(name: anyErrorTypeName)
        declaration.isExistentialError = true
        anyErrorDeclaration = declaration
        registerErrorType(.structure(cancellationError))
        return declaration
    }

    var anyErrorType: TypeRef {
        .enumeration(anyError)
    }

    var cancellationError: StructDecl {
        if let cancellationErrorDeclaration { return cancellationErrorDeclaration }
        let declaration = StructDecl(name: cancellationErrorName)
        cancellationErrorDeclaration = declaration
        allStructs.append(declaration)
        let table = NominalMembers()
        let initializer = FunctionDecl(name: "init", position: 0)
        initializer.result = .structure(declaration)
        table.initializers.append(initializer)
        table.memberwiseInitializer = initializer
        members[ObjectIdentifier(declaration)] = table
        if structs[cancellationErrorName] == nil, enums[cancellationErrorName] == nil {
            structs[cancellationErrorName] = declaration
        }
        return declaration
    }

    var errorDescriptionAlternative: String {
        "Foundation describes URLError, DecodingError and EncodingError in its own words, which the engine cannot match; show your own message, as in catch { message = \"Failed to load\" }, or print the program's own error types"
    }

    func isAnyError(_ type: TypeRef) -> Bool {
        if case .enumeration(let declaration) = solver.shallow(type) { return declaration.isExistentialError }
        return false
    }

    func registerErrorType(_ type: TypeRef) {
        let declaration = anyError
        let name = typeNameForError(type)
        declaration.cases.append(EnumCaseDecl(name: "$\(name)", index: declaration.cases.count, payload: [EnumPayloadField(label: nil, type: type)]))
    }

    private func typeNameForError(_ type: TypeRef) -> String {
        switch type {
        case .structure(let structure): structure.name
        case .enumeration(let enumeration): enumeration.name
        default: "error"
        }
    }

    func errorCaseIndex(of type: TypeRef) -> Int? {
        let resolved = solver.shallow(type)
        return anyError.cases.firstIndex { $0.payload.first?.type == resolved }
    }

    var errorRegisterVariables: ErrorRegisters {
        if let errorRegisters { return errorRegisters }
        let flag = Variable(name: "error.thrown", isMutable: true, type: .bool, owner: main)
        let value = Variable(name: "error.value", isMutable: true, type: .optional(anyErrorType), owner: main)
        for variable in [flag, value] {
            variable.isGlobal = true
            variable.isFileScope = true
        }
        let registers = ErrorRegisters(flag: flag, value: value)
        errorRegisters = registers
        return registers
    }

    func finishErrors() {
        if let errorRegisters {
            main.body = [
                .declare(errorRegisters.flag, Expr(.boolLiteral(false), type: .bool, position: 0)),
                .declare(errorRegisters.value, Expr(.nilLiteral, type: errorRegisters.value.type, position: 0)),
            ] + main.body
        }
        for use in localizedDescriptionUses {
            if let existential = use.existential {
                fillExistentialDescription(existential, at: use.position)
                checkLocalizedDescription(LocalizedDescriptionUse(types: anyError.cases.compactMap { $0.payload.first?.type }, position: use.position, existential: nil))
            } else {
                checkLocalizedDescription(use)
            }
        }
        checkErrorDescriptions()
        fillErrorCodeFunctions()
    }

    private func read(_ variable: Variable, at: Int32) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    func thrownFlag(at: Int32) -> Expr {
        read(errorRegisterVariables.flag, at: at)
    }

    func storeError(_ boxed: Expr, at: Int32) -> Stmt {
        let registers = errorRegisterVariables
        return .block([
            .assign(target: read(registers.value, at: at), value: Expr(.optionalWrap(boxed), type: registers.value.type, position: at), position: at),
            .assign(target: read(registers.flag, at: at), value: Expr(.boolLiteral(true), type: .bool, position: at), position: at),
        ])
    }

    func clearError(at: Int32) -> Stmt {
        let registers = errorRegisterVariables
        return .block([
            .assign(target: read(registers.flag, at: at), value: Expr(.boolLiteral(false), type: .bool, position: at), position: at),
            .assign(target: read(registers.value, at: at), value: Expr(.nilLiteral, type: registers.value.type, position: at), position: at),
        ])
    }

    func boxedError(_ value: Expr, at: Int32) throws -> Expr {
        if isAnyError(value.type) { return value }
        if solver.isPoisoned(value.type) { throw ResolveAbort() }
        guard let index = errorCaseIndex(of: value.type) else {
            throw failure(
                .typeMismatch,
                at: at,
                item: "thrown value of type \(solver.describe(value.type)), which does not conform to Error",
                alternative: "declare it as enum \(solver.describe(value.type)): Error or struct \(solver.describe(value.type)): Error"
            )
        }
        return Expr(.enumCase(anyError, index, [value]), type: anyErrorType, position: at)
    }

    func withErrorContext<T>(_ kind: ErrorContextKind, _ body: () throws -> T) rethrows -> T {
        errorContexts.append(ErrorContext(function: currentFunction, kind: kind))
        defer { errorContexts.removeLast() }
        return try body()
    }

    var isCoveredByTry: Bool {
        errorContexts.contains { context in
            guard context.function === currentFunction else { return false }
            switch context.kind {
            case .marker, .optional, .forced: return true
            case .caught: return false
            }
        }
    }

    func requireErrorHandled(at: Int32) throws {
        var passedInexhaustiveCatch = false
        for context in errorContexts.reversed() where context.function === currentFunction {
            switch context.kind {
            case .marker: continue
            case .optional, .forced: return
            case .caught(let exhaustive):
                if exhaustive { return }
                passedInexhaustiveCatch = true
            }
        }
        if currentFunction.isThrowing || isTopLevelCode { return }
        throw failure(
            .unhandledError,
            at: at,
            item: passedInexhaustiveCatch
                ? "errors thrown from here are not handled because the enclosing catch is not exhaustive"
                : "errors thrown from here are not handled",
            alternative: passedInexhaustiveCatch ? "add a final catch { ... } that takes every error" : errorHandlingAlternative
        )
    }

    private var isTopLevelCode: Bool {
        currentFunction === main && isResolvingTopLevelStatements && fieldDefaultOwner == nil && defaultValueOwner == nil
    }

    func throwingCallee(of value: Expr) -> FunctionDecl? {
        switch value.kind {
        case .call(let function, _), .mutatingCall(let function, _, _), .localCall(_, let function, _):
            function.isThrowing ? function : nil
        case .viewStatements:
            heldInoutCall(in: value).flatMap { throwingCallee(of: $0.call) }
        default:
            nil
        }
    }

    func checkedThrowingCall(_ value: Expr, callee: FunctionDecl) throws -> Expr {
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: value.position, item: "call to \(callee.name) can throw but is not marked with try", alternative: "write try before the call")
        }
        try requireErrorHandled(at: value.position)
        if case .viewStatements(var body, let result) = value.kind, let held = heldInoutCall(in: value) {
            let checked = Expr(.checkedCall(held.call, failed: thrownFlag(at: held.call.position)), type: held.call.type, position: held.call.position)
            body[body.count - 1] = .assign(target: held.target, value: checked, position: held.position)
            return Expr(.viewStatements(body, result: result), type: value.type, position: value.position)
        }
        return Expr(.checkedCall(value, failed: thrownFlag(at: value.position)), type: value.type, position: value.position)
    }

    private func heldInoutCall(in value: Expr) -> (call: Expr, target: Expr, position: Int32)? {
        guard case .viewStatements(let body, let result) = value.kind, case .assign(let target, let call, let position)? = body.last,
              case .variable(let variable) = target.kind, variable === result, case .mutatingCall = call.kind else { return nil }
        return (call, target, position)
    }

    func tryExpression(_ node: TryExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: node)
        switch node.questionOrExclamationMark?.tokenKind {
        case nil:
            return try withErrorContext(.marker) { try expression(node.expression, expected: expected) }
        case .postfixQuestionMark?, .infixQuestionMark?:
            var wrappedExpectation: TypeRef?
            if let expected, case .optional(let wrapped) = solver.shallow(expected) {
                wrappedExpectation = wrapped
            }
            let value = try withErrorContext(.optional) { try expression(node.expression, expected: wrappedExpectation) }
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            let optional: Expr
            if case .optional = solver.shallow(value.type) {
                optional = value
            } else {
                optional = Expr(.optionalWrap(value), type: .optional(value.type), position: at)
            }
            return Expr(.optionalTry(optional, recover: clearError(at: at)), type: optional.type, position: at)
        case .exclamationMark?:
            let value = try withErrorContext(.forced) { try expression(node.expression, expected: expected) }
            return Expr(.forcedTry(value), type: value.type, position: at)
        default:
            throw failure(.unsupportedSyntax, at: at, item: "try \(text(of: node))")
        }
    }

    func throwStatement(_ node: ThrowStmtSyntax) throws -> Stmt {
        let at = position(of: node)
        let value = try expression(node.expression)
        let boxed = try boxedError(value, at: position(of: node.expression))
        try requireErrorHandled(at: at)
        return .throwError(storeError(boxed, at: at))
    }

    func doStatement(_ node: DoStmtSyntax) throws -> Stmt {
        let at = position(of: node)
        if let clause = node.throwsClause {
            throw failure(.unsupportedSyntax, at: position(of: clause), item: "typed throws on do", alternative: "write do { ... } catch { ... }")
        }
        guard !node.catchClauses.isEmpty else {
            return .block(withScope { statements(node.body.statements, isTopLevel: false) })
        }
        let exhaustive = node.catchClauses.contains(where: isExhaustiveCatch)
        let body = withErrorContext(.caught(exhaustive: exhaustive)) {
            withScope { statements(node.body.statements, isTopLevel: false) }
        }
        let registers = errorRegisterVariables
        let caught = Variable(name: "", isMutable: false, type: anyErrorType, owner: currentFunction)
        let caughtValue = read(caught, at: at)
        var cases: [SwitchCase] = []
        for clause in node.catchClauses {
            cases.append(try catchCase(clause))
        }
        recordCatchOrigins(of: cases, body: body)
        if !exhaustive {
            try requireErrorHandled(at: at)
            cases.append(SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [.throwError(storeError(caughtValue, at: at))]))
        }
        let taken = Expr(.forceUnwrap(read(registers.value, at: at)), type: anyErrorType, position: at)
        let dispatch: [Stmt] = [
            .declare(caught, taken),
            clearError(at: at),
            .switchOver(caughtValue, cases, target: JumpTarget()),
        ]
        return .doCatch(body: body, dispatch: dispatch)
    }

    private func isExhaustiveCatch(_ clause: CatchClauseSyntax) -> Bool {
        guard let item = clause.catchItems.first else { return true }
        guard clause.catchItems.count == 1, item.whereClause == nil, let pattern = item.pattern else { return item.pattern == nil && item.whereClause == nil }
        if pattern.is(WildcardPatternSyntax.self) { return true }
        if let binding = pattern.as(ValueBindingPatternSyntax.self) {
            return binding.pattern.is(IdentifierPatternSyntax.self) || binding.pattern.is(WildcardPatternSyntax.self)
        }
        return false
    }

    private func catchCase(_ clause: CatchClauseSyntax) throws -> SwitchCase {
        try withScope {
            guard !clause.catchItems.isEmpty else {
                let error = Variable(name: "error", isMutable: false, type: anyErrorType, owner: currentFunction)
                scope.variables["error"] = error
                return SwitchCase(patterns: [.binding(error)], guardCondition: nil, body: statements(clause.body.statements, isTopLevel: false))
            }
            var patterns: [Pattern] = []
            var guardCondition: Expr?
            var shared: [String: Variable] = [:]
            var firstNames: Set<String>?
            for item in clause.catchItems {
                let pattern = try catchPattern(item, sharing: &shared)
                let names = try boundNames(of: pattern, at: position(of: item))
                if let firstNames, firstNames != names {
                    throw failure(.typeMismatch, at: position(of: item), item: "every pattern in a catch must bind the same variables")
                }
                firstNames = names
                patterns.append(pattern)
                if let whereClause = item.whereClause {
                    guard clause.catchItems.count == 1 else {
                        throw failure(.unsupportedSyntax, at: position(of: whereClause), item: "where clause on a catch with several patterns")
                    }
                    scope.variables.merge(shared) { _, new in new }
                    guardCondition = try coerce(try expression(whereClause.condition, expected: .bool), to: .bool, syntax: whereClause.condition)
                }
            }
            scope.variables.merge(shared) { _, new in new }
            return SwitchCase(patterns: patterns, guardCondition: guardCondition, body: statements(clause.body.statements, isTopLevel: false))
        }
    }

    private func catchPattern(_ item: CatchItemSyntax, sharing shared: inout [String: Variable]) throws -> Pattern {
        let at = position(of: item)
        guard let syntax = item.pattern else {
            throw failure(.unsupportedSyntax, at: at, item: "catch pattern \(text(of: item))")
        }
        if syntax.is(WildcardPatternSyntax.self) { return .wildcard }
        if let isPattern = syntax.as(IsTypePatternSyntax.self) {
            return .enumCase(try errorCase(of: isPattern.type), [.wildcard])
        }
        if let binding = syntax.as(ValueBindingPatternSyntax.self) {
            guard binding.bindingSpecifier.tokenKind == .keyword(.let) else {
                throw failure(.unsupportedSyntax, at: position(of: binding), item: "var in a catch pattern", alternative: "bind with let and copy into a var")
            }
            if let identifier = binding.pattern.as(IdentifierPatternSyntax.self) {
                return .binding(try catchBinding(identifier.identifier.text, type: anyErrorType, sharing: &shared, at: at))
            }
            if binding.pattern.is(WildcardPatternSyntax.self) { return .wildcard }
            if let cast = castPattern(binding.pattern) {
                let index = try errorCase(of: cast.type)
                let type = anyError.cases[index].payload[0].type
                return .enumCase(index, [.binding(try catchBinding(cast.name, type: type, sharing: &shared, at: at))])
            }
        }
        if let cast = castPattern(syntax) {
            let index = try errorCase(of: cast.type)
            let type = anyError.cases[index].payload[0].type
            return .enumCase(index, [.binding(try catchBinding(cast.name, type: type, sharing: &shared, at: at))])
        }
        if let expressionPattern = syntax.as(ExpressionPatternSyntax.self), let base = errorTypeBase(of: expressionPattern.expression) {
            let typeName = base.as(DeclReferenceExprSyntax.self)?.baseName.text
            if try capabilityErrorNamespace(of: base) != nil { try rejectAmbiguousHostType(text(of: base), at: at) }
            guard let type = try typeName.flatMap({ nominalType(named: $0) ?? foundationJSONType(named: $0) }) ?? typeReference(base),
                  let index = errorCaseIndex(of: type) else {
                throw failure(.typeMismatch, at: at, item: "catch pattern \(text(of: syntax)) on a type that does not conform to Error")
            }
            let (inner, bindings) = try resolveCasePattern(syntax, type: type, sharing: shared)
            shared.merge(bindings) { _, new in new }
            return .enumCase(index, [inner])
        }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "catch pattern \(text(of: syntax))",
            alternative: "write catch, catch let error as LoadError, catch is LoadError or catch LoadError.offline"
        )
    }

    private func castPattern(_ syntax: PatternSyntax) -> (name: String, type: TypeSyntax)? {
        guard let expressionPattern = syntax.as(ExpressionPatternSyntax.self) else { return nil }
        if let sequence = expressionPattern.expression.as(SequenceExprSyntax.self) {
            return castSequence(sequence)
        }
        guard let cast = expressionPattern.expression.as(AsExprSyntax.self), cast.questionOrExclamationMark == nil else {
            return nil
        }
        return castOperand(cast.expression).map { ($0, cast.type) }
    }

    private func castSequence(_ sequence: SequenceExprSyntax) -> (name: String, type: TypeSyntax)? {
        let elements = Array(sequence.elements)
        guard elements.count == 3, let cast = elements[1].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil,
              let type = elements[2].as(TypeExprSyntax.self)?.type, let name = castOperand(elements[0]) else {
            return nil
        }
        return (name, type)
    }

    private func castOperand(_ expression: ExprSyntax) -> String? {
        if let inner = expression.as(PatternExprSyntax.self) {
            if let identifier = inner.pattern.as(IdentifierPatternSyntax.self) {
                return identifier.identifier.text
            }
            if let binding = inner.pattern.as(ValueBindingPatternSyntax.self), binding.bindingSpecifier.tokenKind == .keyword(.let),
               let identifier = binding.pattern.as(IdentifierPatternSyntax.self) {
                return identifier.identifier.text
            }
        }
        return expression.as(DeclReferenceExprSyntax.self)?.baseName.text
    }

    private func errorTypeBase(of syntax: ExprSyntax) -> ExprSyntax? {
        let member: MemberAccessExprSyntax?
        if let call = syntax.as(FunctionCallExprSyntax.self) {
            member = call.calledExpression.as(MemberAccessExprSyntax.self)
        } else {
            member = syntax.as(MemberAccessExprSyntax.self)
        }
        guard let base = member?.base else { return nil }
        if base.is(DeclReferenceExprSyntax.self) { return base }
        if let inner = base.as(MemberAccessExprSyntax.self)?.base, inner.is(DeclReferenceExprSyntax.self) { return base }
        return nil
    }

    private func catchBinding(_ name: String, type: TypeRef, sharing shared: inout [String: Variable], at: Int32) throws -> Variable {
        if let existing = shared[name] {
            guard solver.unify(existing.type, type) else {
                throw failure(.typeMismatch, at: at, item: "'\(name)' is bound to both \(solver.describe(existing.type)) and \(solver.describe(type))")
            }
            return existing
        }
        let variable = Variable(name: name, isMutable: false, type: type, owner: currentFunction)
        shared[name] = variable
        return variable
    }

    private func errorCase(of syntax: TypeSyntax) throws -> Int {
        let type = try resolveType(syntax)
        if isAnyError(type) {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "cast to any Error in a catch", alternative: "write catch { ... }, which binds error")
        }
        guard let index = errorCaseIndex(of: type) else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(solver.describe(type)) in a catch, which does not conform to Error")
        }
        return index
    }

    func effectSpecifiers(_ effects: FunctionEffectSpecifiersSyntax?, of function: FunctionDecl, allowsAsync: Bool = false) {
        guard let effects else { return }
        if let throwsClause = effects.throwsClause {
            if throwsClause.throwsSpecifier.tokenKind == .keyword(.rethrows) {
                report(.unsupportedSyntax, at: position(of: throwsClause), item: "rethrows", alternative: "write throws")
            } else if throwsClause.type != nil {
                report(.unsupportedSyntax, at: position(of: throwsClause), item: "typed throws \(text(of: throwsClause))", alternative: "write throws, and catch the type with catch let error as \(throwsClause.type.map { text(of: $0) } ?? "LoadError")")
            } else {
                function.isThrowing = true
            }
        }
        if let asyncSpecifier = effects.asyncSpecifier {
            if allowsAsync {
                function.isAsync = true
            } else {
                report(.unsupportedSyntax, at: position(of: asyncSpecifier), item: "async here")
            }
        }
    }

    func errorMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        guard name == "localizedDescription" else { return nil }
        let isConcreteError = !isAnyError(base.type) && errorCaseIndex(of: base.type) != nil
        guard isAnyError(base.type) || isConcreteError else { return nil }
        if isConcreteError, hasOwnMember(name, on: base.type) { return nil }
        if isConcreteError, hasMember(name, on: base.type) {
            throw failure(.ambiguous, at: at, item: "ambiguous use of 'localizedDescription', declared by a protocol extension and by Error", alternative: "declare localizedDescription in the error type itself, or rename the protocol's member")
        }
        guard importsSwiftUI else {
            throw failure(.unknownName, at: at, item: "localizedDescription", alternative: "import SwiftUI, which brings Foundation's localizedDescription")
        }
        if isAnyError(base.type) {
            let result = Variable(name: "", isMutable: true, type: .string, owner: currentFunction)
            let placeholder = Expr(.viewStatements([], result: result), type: .string, position: at)
            let existential = ExistentialDescriptionUse(placeholder: placeholder, base: base, owner: currentFunction)
            localizedDescriptionUses.append(LocalizedDescriptionUse(types: [], position: at, existential: existential))
            return placeholder
        }
        guard errorCaseIndex(of: base.type) != nil else { return nil }
        localizedDescriptionUses.append(LocalizedDescriptionUse(types: [solver.shallow(base.type)], position: at, existential: nil))
        return localizedDescription(of: base, at: at)
    }

    private func fillExistentialDescription(_ use: ExistentialDescriptionUse, at: Int32) {
        guard case .viewStatements(_, let result) = use.placeholder.kind else { return }
        let cases = anyError.cases.map { errorCase -> SwitchCase in
            let payload = Variable(name: "", isMutable: false, type: errorCase.payload[0].type, owner: use.owner)
            let description = localizedDescription(of: Expr(.variable(payload), type: payload.type, position: at), at: at)
            return SwitchCase(
                patterns: [.enumCase(errorCase.index, [.binding(payload)])],
                guardCondition: nil,
                body: [.assign(target: Expr(.variable(result), type: .string, position: at), value: description, position: at)]
            )
        }
        use.placeholder.kind = .viewStatements([.switchOver(use.base, cases, target: JumpTarget())], result: result)
    }

    private func localizedDescription(of value: Expr, at: Int32) -> Expr {
        if isDecodingError(value.type) {
            return decodingErrorDescription(value, at: at)
        }
        if isEncodingError(value.type) {
            return encodingErrorDescription(value, at: at)
        }
        if isURLError(value.type) {
            return Expr(.field(value, 1), type: .string, position: at)
        }
        if case .structure(let structure) = solver.shallow(value.type), structure === cancellationErrorDeclaration {
            let domain = Expr(.stringLiteral("Swift.CancellationError"), type: .string, position: at)
            return library(.errorFallbackDescription, [domain, integerConstant(1, at: at)], .string, at: at)
        }
        let fallback = foundationFallbackDescription(of: value, at: at)
        let description: Expr
        switch errorDescriptionWitness(of: value.type) {
        case .computed(let getter)?:
            description = Expr(.call(getter, [value]), type: getter.result, position: at)
        case .stored(let index, let field)?:
            description = Expr(.field(value, index), type: field.type, position: at)
        case nil:
            return fallback
        }
        return Expr(.nilCoalesce(description, fallback), type: .string, position: at)
    }

    private func foundationFallbackDescription(of value: Expr, at: Int32) -> Expr {
        let domain = Expr(.stringLiteral("\(programModuleName).\(errorDomainTypeName(of: value.type))"), type: .string, position: at)
        return library(.errorFallbackDescription, [domain, errorCode(of: value, at: at)], .string, at: at)
    }

    private func errorDomainTypeName(of type: TypeRef) -> String {
        switch solver.shallow(type) {
        case .structure(let structure): structure.printedName ?? structure.name
        case .enumeration(let enumeration): enumeration.printedName ?? enumeration.name
        default: solver.describe(type)
        }
    }

    private func errorCode(of value: Expr, at: Int32) -> Expr {
        guard case .enumeration(let enumeration) = solver.shallow(value.type) else { return integerConstant(1, at: at) }
        let identity = ObjectIdentifier(enumeration)
        if enumRawTypes[identity].map({ solver.shallow($0) }) == .int, let rawValue = members[identity]?.computed["rawValue"] {
            return Expr(.call(rawValue, [value]), type: .int, position: at)
        }
        guard !enumeration.cases.isEmpty else { return integerConstant(0, at: at) }
        return Expr(.call(errorCodeFunction(of: enumeration), [value]), type: .int, position: at)
    }

    private func errorCodeFunction(of enumeration: EnumDecl) -> FunctionDecl {
        let identity = ObjectIdentifier(enumeration)
        if let existing = errorCodeFunctions[identity] { return existing.function }
        let position = enumDeclarations[identity]?.position ?? 0
        let function = FunctionDecl(name: "errorCode", position: position)
        function.result = .int
        function.selfVariable = Variable(name: "self", isMutable: false, type: .enumeration(enumeration), owner: function)
        allFunctions.append(function)
        persistentFunctions.insert(ObjectIdentifier(function))
        errorCodeFunctions[identity] = ErrorCodeFunction(enumeration: enumeration, function: function)
        return function
    }

    private func fillErrorCodeFunctions() {
        for entry in errorCodeFunctions.values {
            let enumeration = entry.enumeration
            let function = entry.function
            guard let selfVariable = function.selfVariable else { continue }
            let subject = Expr(.variable(selfVariable), type: .enumeration(enumeration), position: function.position)
            let tagOrder = enumeration.cases.filter { takesStorage($0) == true } + enumeration.cases.filter { takesStorage($0) != true }
            let cases = tagOrder.enumerated().map { code, enumCase in
                SwitchCase(
                    patterns: [.enumCase(enumCase.index, enumCase.payload.map { _ in .wildcard })],
                    guardCondition: nil,
                    body: [.returnValue(integerConstant(code, at: function.position), position: function.position)]
                )
            }
            function.body = [.switchOver(subject, cases, target: JumpTarget())]
        }
    }

    private func errorDescriptionWitness(of type: TypeRef) -> MemberWitness? {
        guard let identity = nominalIdentity(solver.shallow(type)), localizedErrorTypes.contains(identity) else { return nil }
        return memberWitness(named: "errorDescription", of: type)
    }

    func memberWitness(named name: String, of type: TypeRef) -> MemberWitness? {
        switch solver.shallow(type) {
        case .structure(let structure):
            if let index = structure.fields.firstIndex(where: { $0.name == name && !$0.isStateBox }) {
                return .stored(index, structure.fields[index])
            }
            return members[ObjectIdentifier(structure)]?.computed[name].map(MemberWitness.computed)
        case .enumeration(let enumeration):
            return members[ObjectIdentifier(enumeration)]?.computed[name].map(MemberWitness.computed)
        default:
            return nil
        }
    }

    private func takesStorage(_ enumCase: EnumCaseDecl) -> Bool? {
        var answer: Bool? = false
        for field in enumCase.payload {
            switch isZeroSized(field.type, depth: 0) {
            case false?: return true
            case nil: answer = nil
            case true?: continue
            }
        }
        return answer
    }

    private func isZeroSized(_ type: TypeRef, depth: Int) -> Bool? {
        guard depth < 16 else { return nil }
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .substring, .character, .date, .uuid, .array, .optional, .sequence:
            return false
        case .void:
            return true
        case .enumeration(let enumeration) where enumeration.isExistentialError:
            return false
        case .structure where isClassType(type):
            return false
        case .structure(let structure):
            guard nominalDeclarations[ObjectIdentifier(structure)] != nil, !isGenericNominal(type) else { return nil }
            var answer: Bool? = true
            for field in structure.fields {
                switch isZeroSized(field.type, depth: depth + 1) {
                case false?: return false
                case nil: answer = nil
                case true?: continue
                }
            }
            return answer
        case .enumeration(let enumeration):
            guard nominalDeclarations[ObjectIdentifier(enumeration)] != nil, !enumeration.isExistentialError, !isGenericNominal(type) else { return nil }
            if enumeration.cases.count > 1 { return false }
            guard let only = enumeration.cases.first else { return nil }
            return takesStorage(only).map { !$0 }
        default:
            return nil
        }
    }

    private func checkLocalizedDescription(_ use: LocalizedDescriptionUse) {
        for type in use.types {
            if case .structure(let structure) = type, structure === cancellationErrorDeclaration { continue }
            if isFoundationJSONError(type) || isURLError(type) { continue }
            let witness = errorDescriptionWitness(of: type)
            if case .computed(let getter)? = witness, solver.shallow(getter.result) == .optional(.string), alwaysReturnsSomeValue(getter.body) { continue }
            if let reason = unmatchedFallbackReason(of: type) {
                report(
                    .unsupportedMember,
                    at: use.position,
                    item: "localizedDescription of \(solver.describe(type)), \(reason)",
                    alternative: "conform \(solver.describe(type)) to LocalizedError and return a String from errorDescription on every path"
                )
                continue
            }
            if let witness, solver.shallow(witness.type) != .optional(.string) {
                report(
                    .unsupportedMember,
                    at: use.position,
                    item: "localizedDescription of \(solver.describe(type)), whose errorDescription is not a String?",
                    alternative: "declare var errorDescription: String?"
                )
            }
        }
    }

    private func unmatchedFallbackReason(of type: TypeRef) -> String? {
        guard let identity = nominalIdentity(solver.shallow(type)) else { return "which is not a program type" }
        if isClassType(type) {
            return "a class, for which Foundation's fallback text is not matched"
        }
        if archetypes.contains(identity) || errorDomainTypeName(of: type).contains("<") || isGenericNominal(type) {
            return "a generic type, which Foundation's fallback text spells with its type arguments"
        }
        if localizedErrorTypes.contains(identity), memberWitness(named: "failureReason", of: type) != nil {
            return "whose failureReason Foundation shows when errorDescription is nil"
        }
        if case .enumeration(let enumeration) = solver.shallow(type), enumRawTypes[identity] == nil, enumeration.cases.contains(where: { takesStorage($0) == nil }) {
            return "an enum with a payload whose size the engine cannot tell, which decides the error code Foundation shows"
        }
        return nil
    }

    private func isGenericNominal(_ type: TypeRef) -> Bool {
        let name: String
        switch solver.shallow(type) {
        case .structure(let structure): name = structure.name
        case .enumeration(let enumeration): name = enumeration.name
        default: return false
        }
        let simpleName = name.split(separator: ".").last.map(String.init) ?? name
        return genericDeclarations[name] != nil || genericDeclarations[simpleName] != nil
    }

    private func alwaysReturnsSomeValue(_ body: [Stmt]) -> Bool {
        var returns: [Expr?] = []
        collectReturns(body, into: &returns)
        return !returns.isEmpty && returns.allSatisfy { $0.map(isSomeValue) == true }
    }

    private func isSomeValue(_ value: Expr) -> Bool {
        switch value.kind {
        case .optionalWrap:
            return true
        case .ternary(_, let then, let otherwise):
            return isSomeValue(then) && isSomeValue(otherwise)
        case .viewStatements(let body, let result):
            var assigned: [Expr] = []
            collectAssignments(to: result, in: body, into: &assigned)
            return !assigned.isEmpty && assigned.allSatisfy(isSomeValue)
        default:
            return false
        }
    }

    private func collectAssignments(to result: Variable, in body: [Stmt], into assigned: inout [Expr]) {
        for statement in body {
            switch statement {
            case .assign(let target, let value, _):
                if case .variable(let variable) = target.kind, variable === result { assigned.append(value) }
            case .ifElse(_, let then, let otherwise):
                collectAssignments(to: result, in: then, into: &assigned)
                collectAssignments(to: result, in: otherwise, into: &assigned)
            case .switchOver(_, let cases, _):
                cases.forEach { collectAssignments(to: result, in: $0.body, into: &assigned) }
            case .block(let inner):
                collectAssignments(to: result, in: inner, into: &assigned)
            default:
                continue
            }
        }
    }

    private func collectReturns(_ body: [Stmt], into returns: inout [Expr?]) {
        for statement in body {
            switch statement {
            case .returnValue(let value, _):
                returns.append(value)
            case .ifElse(_, let then, let otherwise):
                collectReturns(then, into: &returns)
                collectReturns(otherwise, into: &returns)
            case .guardElse(_, let otherwise):
                collectReturns(otherwise, into: &returns)
            case .switchOver(_, let cases, _):
                cases.forEach { collectReturns($0.body, into: &returns) }
            case .block(let inner), .whileLoop(_, let inner, _), .repeatWhile(let inner, _, _), .forArray(_, _, let inner, _),
                 .optionalChained(_, _, let inner):
                collectReturns(inner, into: &returns)
            case .forRange(_, _, _, _, let inner, _, _):
                collectReturns(inner, into: &returns)
            case .doCatch(let inner, let dispatch):
                collectReturns(inner, into: &returns)
                collectReturns(dispatch, into: &returns)
            default:
                continue
            }
        }
    }
}
