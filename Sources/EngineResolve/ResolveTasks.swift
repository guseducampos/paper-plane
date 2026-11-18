import EngineDiagnostics
import EngineIR
import SwiftSyntax

let taskModifierAPI = -42
let refreshableAPI = -43
let taskHandleName = "Task"
private let taskAlternative = "start async work with .task { } on a view, or Task { } in an action"
private let offMainActorAlternative = "declare the async function inside the view, or mark it @MainActor, so it runs on the main actor as the engine runs it"
private let durationAlternative = "write Task.sleep(for: .seconds(1)) or .milliseconds(300)"
let concurrencyAlternative = "the engine runs every program on the main actor; use .task { } with Task.sleep, or Task { } in an action"
let networkingAlternative = "decode JSON with JSONDecoder, and fetch it with URLSession.shared.data(from:) from a host the program is allowed to reach"
private let durationFactors: [String: Double] = ["seconds": 1e9, "milliseconds": 1e6, "microseconds": 1e3, "nanoseconds": 1]

extension Resolver {
    func isMainActorContext(_ function: FunctionDecl) -> Bool {
        var current: FunctionDecl? = function
        while let candidate = current {
            if candidate === main || mainActorFunctions.contains(ObjectIdentifier(candidate)) { return true }
            if let selfVariable = candidate.selfVariable, case .structure(let structure) = selfVariable.type, viewStructs[ObjectIdentifier(structure)] != nil {
                return true
            }
            if let selfVariable = candidate.selfVariable, classOwner(of: selfVariable.type)?.isMainActor == true {
                return true
            }
            if isMainActorClass(staticFunctionOwners[ObjectIdentifier(candidate)].map(solver.shallow)) {
                return true
            }
            current = candidate.parent
        }
        return false
    }

    func declareAsyncEffects(_ node: FunctionDeclSyntax, of function: FunctionDecl, owner: TypeRef?, at: Int32) {
        let isMainActorAttribute = text(of: node.attributes) == "@MainActor"
        if isMainActorAttribute {
            if owner == nil, node.signature.effectSpecifiers?.asyncSpecifier != nil {
                mainActorFunctions.insert(ObjectIdentifier(function))
            } else if !isViewOwner(owner), !isMainActorClass(owner) {
                report(.unsupportedSyntax, at: at, item: "@MainActor here", alternative: "write @MainActor only on an async function at the top level, or on a view and its methods, where it changes nothing")
            }
        }
        guard let asyncSpecifier = node.signature.effectSpecifiers?.asyncSpecifier else {
            effectSpecifiers(node.signature.effectSpecifiers, of: function)
            return
        }
        guard isViewOwner(owner) || isMainActorClass(owner) || (owner == nil && isMainActorAttribute) else {
            let alternative = isClassType(owner ?? .void) ? "mark the class @MainActor, so its async methods run on the main actor as the engine runs them" : offMainActorAlternative
            report(.asyncContext, at: position(of: asyncSpecifier), item: "async function \(function.name), which Swift runs off the main actor", alternative: alternative)
            return
        }
        if node.modifiers.contains(where: { $0.name.text == "mutating" }) {
            report(.unsupportedSyntax, at: position(of: asyncSpecifier), item: "mutating async method", alternative: "keep the state in @State and change it after the await")
            return
        }
        effectSpecifiers(node.signature.effectSpecifiers, of: function, allowsAsync: true)
        usesTasks = true
    }

    func isViewOwner(_ owner: TypeRef?) -> Bool {
        guard case .structure(let structure)? = owner else { return false }
        return viewStructs[ObjectIdentifier(structure)] != nil
    }

    private var isInsideAwait: Bool {
        awaitContexts.contains { $0 === currentFunction }
    }

    private var isAsyncContext: Bool {
        currentFunction.isAsync || (currentFunction === main && isResolvingTopLevelStatements && fieldDefaultOwner == nil && defaultValueOwner == nil)
    }

    func awaitExpression(_ node: AwaitExprSyntax, expected: TypeRef?) throws -> Expr {
        awaitContexts.append(currentFunction)
        defer { awaitContexts.removeLast() }
        return try expression(node.expression, expected: expected)
    }

    func requireAsyncContext(_ item: String, at: Int32) throws {
        guard isInsideAwait else {
            throw failure(.asyncContext, at: at, item: "\(item) is async but is not marked with await", alternative: "write await before it")
        }
        guard isAsyncContext else {
            throw failure(.asyncContext, at: at, item: "\(item) is async, in a function that does not support concurrency", alternative: taskAlternative)
        }
        if currentFunction === main {
            usesTopLevelAwait = true
            if topLevelAwaitPosition == nil { topLevelAwaitPosition = at }
        }
        usesTasks = true
    }

    func checkedAsyncCall(_ value: Expr) throws -> Expr {
        guard let callee = asyncCallee(of: value) else { return value }
        try requireAsyncContext("call to \(callee.name)", at: value.position)
        return value
    }

    private func asyncCallee(of value: Expr) -> FunctionDecl? {
        switch value.kind {
        case .call(let function, _), .mutatingCall(let function, _, _), .localCall(_, let function, _):
            function.isAsync ? function : nil
        default:
            nil
        }
    }

    func finishTasks() {
        if let topLevelAwaitPosition, rootViewExists {
            report(.asyncContext, at: topLevelAwaitPosition, item: "await in top-level code of a program with ContentView", alternative: "start async work with .task { } on a view")
        }
    }

    var taskHandle: StructDecl {
        if let taskHandleDeclaration { return taskHandleDeclaration }
        let declaration = StructDecl(name: taskHandleName)
        declaration.fields = [StructField(name: "$task", isMutable: false, type: .int, hasDefault: false)]
        taskHandleDeclaration = declaration
        allStructs.append(declaration)
        let table = NominalMembers()
        table.hasExplicitInitializer = true
        let cancel = FunctionDecl(name: "cancel", position: 0)
        let selfVariable = Variable(name: "self", isMutable: false, type: .structure(declaration), owner: cancel)
        cancel.selfVariable = selfVariable
        cancel.result = .void
        let identifier = Expr(.field(Expr(.variable(selfVariable), type: selfVariable.type, position: 0), 0), type: .int, position: 0)
        cancel.body = [.expression(library(.cancelTask, [identifier], .void, at: 0))]
        allFunctions.append(cancel)
        persistentFunctions.insert(ObjectIdentifier(cancel))
        table.methods["cancel"] = [cancel]
        members[ObjectIdentifier(declaration)] = table
        if structs[taskHandleName] == nil, enums[taskHandleName] == nil {
            structs[taskHandleName] = declaration
        }
        return declaration
    }

    func isTaskName(_ name: String) -> Bool {
        name == taskHandleName && (structs[taskHandleName] == nil || structs[taskHandleName] === taskHandleDeclaration) && enums[taskHandleName] == nil
    }

    func taskHandleType(_ node: IdentifierTypeSyntax) throws -> TypeRef? {
        guard isTaskName(node.name.text), let arguments = node.genericArgumentClause?.arguments else { return nil }
        let names = arguments.map { text(of: $0.argument) }
        guard names.count == 2, ["Void", "()"].contains(names[0]), ["Never", "Error", "any Error"].contains(names[1]) else {
            throw failure(.unsupportedType, at: position(of: node), item: "type \(text(of: node))", alternative: "store a task as Task<Void, Never>, and keep its result in @State")
        }
        return .structure(taskHandle)
    }

    func taskCall(_ node: FunctionCallExprSyntax, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        if let callee = node.calledExpression.as(DeclReferenceExprSyntax.self) {
            let name = callee.baseName.text
            if isTaskName(name), lookup(name) == nil {
                return try taskCreation(callArguments, at: at)
            }
            if concurrencyFunctions.contains(name), lookup(name) == nil, globalFunctions[name] == nil {
                throw failure(.unsupportedSyntax, at: at, item: name, alternative: concurrencyAlternative)
            }
            return nil
        }
        guard let member = node.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base?.as(DeclReferenceExprSyntax.self) else {
            return nil
        }
        let baseName = base.baseName.text
        let name = member.declName.baseName.text
        if baseName == "MainActor", lookup(baseName) == nil, nominalType(named: baseName) == nil {
            throw failure(.unsupportedSyntax, at: at, item: "MainActor.\(name)", alternative: "leave it out; the program already runs on the main actor")
        }
        guard isTaskName(baseName), lookup(baseName) == nil else { return nil }
        switch name {
        case "sleep":
            return try taskSleep(callArguments, at: at)
        case "checkCancellation":
            guard callArguments.items.isEmpty else { throw failure(.wrongArguments, at: at, item: "Task.checkCancellation takes no arguments") }
            return try cancellationCheck(at: at)
        case "yield":
            guard callArguments.items.isEmpty else { throw failure(.wrongArguments, at: at, item: "Task.yield takes no arguments") }
            try requireAsyncContext("Task.yield()", at: at)
            let ignored = Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)
            let result = Variable(name: "", isMutable: true, type: .void, owner: currentFunction)
            return Expr(.viewStatements([.expression(ignored)], result: result), type: .void, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Task.\(name)", alternative: taskAlternative)
        }
    }

    func taskStaticMember(_ node: MemberAccessExprSyntax, at: Int32) throws -> Expr? {
        guard let base = node.base?.as(DeclReferenceExprSyntax.self), isTaskName(base.baseName.text), lookup(base.baseName.text) == nil else {
            return nil
        }
        guard node.declName.baseName.text == "isCancelled" else {
            throw failure(.unsupportedMember, at: at, item: "Task.\(node.declName.baseName.text)", alternative: taskAlternative)
        }
        return library(.taskIsCancelled, [], .bool, at: at)
    }

    private func taskCreation(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil || argument.label == "operation",
              let closureSyntax = argument.value.as(ClosureExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "Task arguments", alternative: "write Task { ... } with one closure")
        }
        guard isMainActorContext(currentFunction) else {
            throw failure(.asyncContext, at: at, item: "Task created off the main actor, whose closure Swift runs off the main actor", alternative: "create the task in a view, an action or top-level code")
        }
        usesTasks = true
        pendingClosureEffects = ClosureEffects(isAsync: true, isThrowing: true)
        let body = try escapingClosure(closureSyntax, expected: .function(parameters: [], result: .void))
        let identifier = library(.startTask, [body], .int, at: at)
        return Expr(.structInit(taskHandle, [identifier]), type: .structure(taskHandle), position: at)
    }

    private func taskSleep(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first else {
            throw failure(.wrongArguments, at: at, item: "Task.sleep arguments", alternative: durationAlternative)
        }
        let nanoseconds: Expr
        switch argument.label {
        case "for":
            nanoseconds = try durationNanoseconds(argument.value, at: argument.position)
        case "nanoseconds":
            guard let literal = argument.value.as(IntegerLiteralExprSyntax.self), let value = Int(literal.literal.text.filter { $0 != "_" }) else {
                throw failure(.unsupportedSyntax, at: argument.position, item: "Task.sleep(nanoseconds:) with a value that is not a literal", alternative: durationAlternative)
            }
            nanoseconds = integerConstant(value, at: at)
        default:
            throw failure(.unsupportedSyntax, at: argument.position, item: "Task.sleep(\(argument.label ?? "_"):)", alternative: durationAlternative)
        }
        try requireAsyncContext("Task.sleep", at: at)
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to Task.sleep can throw but is not marked with try", alternative: "write try await Task.sleep(...), or try? to ignore cancellation")
        }
        try requireErrorHandled(at: at)
        let cancelled = Variable(name: "", isMutable: false, type: .bool, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .void, owner: currentFunction)
        let throwCancellation = Stmt.throwError(storeError(cancellationValue(at: at), at: at))
        return Expr(.viewStatements([
            .declare(cancelled, Expr(.builtin(.taskSleep, [nanoseconds]), type: .bool, position: at)),
            .ifElse([.boolean(Expr(.variable(cancelled), type: .bool, position: at))], then: [throwCancellation], otherwise: []),
        ], result: result), type: .void, position: at)
    }

    private func cancellationCheck(at: Int32) throws -> Expr {
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to Task.checkCancellation can throw but is not marked with try", alternative: "write try Task.checkCancellation()")
        }
        try requireErrorHandled(at: at)
        let result = Variable(name: "", isMutable: true, type: .void, owner: currentFunction)
        let throwCancellation = Stmt.throwError(storeError(cancellationValue(at: at), at: at))
        return Expr(.viewStatements([
            .ifElse([.boolean(library(.taskIsCancelled, [], .bool, at: at))], then: [throwCancellation], otherwise: []),
        ], result: result), type: .void, position: at)
    }

    private func cancellationValue(at: Int32) -> Expr {
        let value = Expr(.structInit(cancellationError, []), type: .structure(cancellationError), position: at)
        let index = errorCaseIndex(of: .structure(cancellationError)) ?? 0
        return Expr(.enumCase(anyError, index, [value]), type: anyErrorType, position: at)
    }

    private func durationNanoseconds(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              member.base == nil || member.base.map({ text(of: $0) }) == "Duration",
              let factor = durationFactors[member.declName.baseName.text], call.arguments.count == 1, let argument = call.arguments.first,
              argument.label == nil, call.trailingClosure == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "duration \(text(of: syntax))", alternative: durationAlternative)
        }
        let value = try expression(argument.expression)
        let seconds: Expr
        switch solver.shallow(value.type) {
        case .int:
            seconds = Expr(.builtin(.numericConversion, [value]), type: .double, position: at)
        case .double:
            seconds = value
        default:
            if solver.isLiteralVariable(value.type) {
                seconds = try coerce(value, to: .double, syntax: argument.expression)
            } else {
                if solver.isPoisoned(value.type) { throw ResolveAbort() }
                throw failure(.typeMismatch, at: at, item: "duration of \(solver.describe(value.type))", alternative: durationAlternative)
            }
        }
        let scaled = Expr(.arithmetic(.multiply, seconds, Expr(.floatLiteral(factor), type: .double, position: at)), type: .double, position: at)
        return library(.durationNanoseconds, [scaled], .int, at: at)
    }

    func taskModifier(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        var closureSyntax = call.trailingClosure
        var identity: ExprSyntax?
        for argument in call.arguments {
            switch argument.label?.text {
            case "id": identity = argument.expression
            case nil where closureSyntax == nil && argument.expression.is(ClosureExprSyntax.self):
                closureSyntax = argument.expression.as(ClosureExprSyntax.self)
            case "priority":
                throw failure(.unsupportedSyntax, at: position(of: argument), item: "task priority", alternative: "leave it out; every task runs on the main actor")
            default:
                throw failure(.unsupportedSyntax, at: position(of: argument), item: "task argument \(argument.label?.text ?? "_")", alternative: "write .task { ... } or .task(id: value) { ... }")
            }
        }
        guard let closureSyntax, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "task without a closure", alternative: "write .task { ... }")
        }
        usesTasks = true
        let key = try identity.map { try taskKey($0, at: at) }
        pendingClosureEffects = ClosureEffects(isAsync: true, isThrowing: false)
        let action = try escapingClosure(closureSyntax, expected: .function(parameters: [], result: .void))
        return Expr(.view(api: taskModifierAPI, arguments: [receiver, action, key]), type: .view, position: at)
    }

    func refreshableModifier(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        var closureSyntax = call.trailingClosure
        for argument in call.arguments {
            guard argument.label?.text == "action", closureSyntax == nil, let written = argument.expression.as(ClosureExprSyntax.self) else {
                throw failure(.unsupportedSyntax, at: position(of: argument), item: "refreshable argument \(argument.label?.text ?? "_")", alternative: "write .refreshable { await load() }")
            }
            closureSyntax = written
        }
        guard let closureSyntax, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "refreshable without a closure", alternative: "write .refreshable { await load() }")
        }
        usesTasks = true
        pendingClosureEffects = ClosureEffects(isAsync: true, isThrowing: false)
        let action = try escapingClosure(closureSyntax, expected: .function(parameters: [], result: .void))
        return Expr(.view(api: refreshableAPI, arguments: [receiver, action]), type: .view, position: at)
    }

    private func taskKey(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        let value = try expression(syntax)
        if solver.isLiteralVariable(value.type) {
            return try coerce(value, to: .int, syntax: syntax)
        }
        switch solver.shallow(value.type) {
        case .int, .string:
            return value
        case .bool:
            return Expr(.ternary(value, integerConstant(1, at: at), integerConstant(0, at: at)), type: .int, position: at)
        case .enumeration(let enumeration) where !enumeration.hasPayloads && !enumeration.isExistentialError:
            guard let index = caseIndexFunctions[ObjectIdentifier(enumeration)] else { break }
            return Expr(.call(index, [value]), type: .int, position: at)
        default:
            break
        }
        if solver.isPoisoned(value.type) { throw ResolveAbort() }
        throw failure(.unsupportedType, at: position(of: syntax), item: "task id of type \(solver.describe(value.type))", alternative: "use an Int, String, Bool or an enum without payloads as the id")
    }

    func makeTaskInvoker() -> FunctionDecl? {
        guard usesTasks else { return nil }
        let function = FunctionDecl(name: "taskInvoker", position: 0)
        let closure = Variable(name: "task", isMutable: false, type: .function(parameters: [], result: .void), owner: function)
        function.parameters = [Parameter(label: nil, variable: closure, defaultValue: nil)]
        function.result = .void
        let invoke = Expr(.closureCall(Expr(.variable(closure), type: closure.type, position: 0), []), type: .void, position: 0)
        let checked = Expr(.checkedCall(invoke, failed: thrownFlag(at: 0)), type: .void, position: 0)
        function.body = [.doCatch(body: [.expression(checked)], dispatch: [clearError(at: 0)])]
        allFunctions.append(function)
        return function
    }
}

struct ClosureEffects {
    let isAsync: Bool
    let isThrowing: Bool
}

private let concurrencyFunctions: Set<String> = [
    "withTaskGroup", "withThrowingTaskGroup", "withDiscardingTaskGroup", "withThrowingDiscardingTaskGroup",
    "withCheckedContinuation", "withCheckedThrowingContinuation", "withUnsafeContinuation", "withUnsafeThrowingContinuation",
    "withTaskCancellationHandler",
]
