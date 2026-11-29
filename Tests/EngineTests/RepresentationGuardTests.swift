import EngineCompile
import EngineDiagnostics
import EngineIR
import EngineVM
import Testing

private func programPassing(_ argumentType: TypeRef, literal: ExprKind, to parameterType: TypeRef) -> ResolvedProgram {
    let callee = FunctionDecl(name: "callee", position: 0)
    callee.parameters = [Parameter(label: nil, variable: Variable(name: "value", isMutable: false, type: parameterType, owner: callee), defaultValue: nil)]
    let main = FunctionDecl(name: "main", position: 0)
    main.body = [.expression(Expr(.call(callee, [Expr(literal, type: argumentType, position: 0)]), type: .void, position: 0))]
    return ResolvedProgram(main: main, functions: [main, callee], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: [])
}

private func closureProgram(passing given: TypeRef, to expected: TypeRef) -> ResolvedProgram {
    let closure = FunctionDecl(name: "closure", position: 0)
    if case .function(let parameters, let result) = given {
        closure.parameters = parameters.map { Parameter(label: nil, variable: Variable(name: "value", isMutable: false, type: $0, owner: closure), defaultValue: nil) }
        closure.result = result
    }
    let callee = FunctionDecl(name: "callee", position: 0)
    callee.parameters = [Parameter(label: nil, variable: Variable(name: "make", isMutable: false, type: expected, owner: callee), defaultValue: nil)]
    let main = FunctionDecl(name: "main", position: 0)
    main.body = [.expression(Expr(.call(callee, [Expr(.closure(closure), type: given, position: 0)]), type: .void, position: 0))]
    return ResolvedProgram(main: main, functions: [main, callee, closure], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: [])
}

@Test func theCompilerRefusesAnArgumentStoredInOtherRegistersThanItsParameter() {
    let compilation = compile(programPassing(.int, literal: .integerLiteral(1, 1), to: .string), map: SourceMap(source: ""))
    #expect(compilation.program == nil)
    #expect(compilation.diagnostics.map(\.code) == [.typeMismatch])
}

@Test func theCompilerRefusesAClosureWhoseParametersUseOtherRegisters() {
    let intClosure = TypeRef.function(parameters: [.int], result: .void)
    let stringClosure = TypeRef.function(parameters: [.string], result: .void)
    for (given, expected) in [(intClosure, stringClosure), (stringClosure, intClosure)] {
        let compilation = compile(closureProgram(passing: given, to: expected), map: SourceMap(source: ""))
        #expect(compilation.program == nil)
        #expect(compilation.diagnostics.map(\.code) == [.typeMismatch])
    }
}

@Test func theCompilerAcceptsArgumentsThatShareTheirParametersRegisters() {
    let closure = TypeRef.function(parameters: [.int], result: .double)
    let compilation = compile(closureProgram(passing: closure, to: .function(parameters: [.bool], result: .date)), map: SourceMap(source: ""))
    #expect(compilation.diagnostics.isEmpty)
    #expect(compilation.program != nil)
}

private func mainCalling(_ expression: Expr, functions: [FunctionDecl]) -> ResolvedProgram {
    let main = FunctionDecl(name: "main", position: 0)
    main.body = [.expression(expression)]
    return ResolvedProgram(main: main, functions: [main] + functions, typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: [])
}

private func refusedOnce(_ program: ResolvedProgram) {
    let compilation = compile(program, map: SourceMap(source: ""))
    #expect(compilation.program == nil)
    #expect(compilation.diagnostics.map(\.code) == [.typeMismatch])
}

@Test func theCompilerRefusesAMutatingCallWithAnArgumentInOtherRegisters() {
    let box = StructDecl(name: "Box")
    box.fields = [StructField(name: "value", isMutable: true, type: .int, hasDefault: false)]
    let change = FunctionDecl(name: "change", position: 0)
    change.isMutating = true
    change.selfVariable = Variable(name: "self", isMutable: true, type: .structure(box), owner: change)
    change.parameters = [Parameter(label: nil, variable: Variable(name: "text", isMutable: false, type: .string, owner: change), defaultValue: nil)]
    let main = FunctionDecl(name: "main", position: 0)
    let local = Variable(name: "box", isMutable: true, type: .structure(box), owner: main)
    let place = Expr(.variable(local), type: .structure(box), position: 0)
    let created = Expr(.structInit(box, [Expr(.integerLiteral(1, 1), type: .int, position: 0)]), type: .structure(box), position: 0)
    main.body = [
        .declare(local, created),
        .expression(Expr(.mutatingCall(change, target: place, [Expr(.integerLiteral(2, 2), type: .int, position: 0)]), type: .void, position: 0)),
    ]
    refusedOnce(ResolvedProgram(main: main, functions: [main, change], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: []))
}

@Test func theCompilerRefusesALocalClosureCallWithAnArgumentInOtherRegisters() {
    let local = FunctionDecl(name: "local", position: 0)
    local.parameters = [Parameter(label: nil, variable: Variable(name: "text", isMutable: false, type: .string, owner: local), defaultValue: nil)]
    let main = FunctionDecl(name: "main", position: 0)
    let holder = Variable(name: "local", isMutable: false, type: local.functionType, owner: main)
    main.body = [
        .declare(holder, Expr(.closure(local), type: local.functionType, position: 0)),
        .expression(Expr(.localCall(holder, local, [Expr(.integerLiteral(2, 2), type: .int, position: 0)]), type: .void, position: 0)),
    ]
    refusedOnce(ResolvedProgram(main: main, functions: [main, local], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: []))
}

@Test func theCompilerRefusesACallWithMoreArgumentsThanParameters() {
    let callee = FunctionDecl(name: "callee", position: 0)
    callee.parameters = [Parameter(label: nil, variable: Variable(name: "value", isMutable: false, type: .int, owner: callee), defaultValue: nil)]
    let one = Expr(.integerLiteral(1, 1), type: .int, position: 0)
    refusedOnce(mainCalling(Expr(.call(callee, [one, one]), type: .void, position: 0), functions: [callee]))
}

@Test func theCompilerRefusesAClosureUsedAsATypeWithOtherRegisters() {
    let closure = FunctionDecl(name: "closure", position: 0)
    closure.parameters = [Parameter(label: nil, variable: Variable(name: "text", isMutable: false, type: .string, owner: closure), defaultValue: nil)]
    let retyped = Expr(.closure(closure), type: .function(parameters: [.int], result: .void), position: 0)
    let main = FunctionDecl(name: "main", position: 0)
    let holder = Variable(name: "make", isMutable: false, type: retyped.type, owner: main)
    main.body = [.declare(holder, retyped)]
    refusedOnce(ResolvedProgram(main: main, functions: [main, closure], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: []))
}

@Test func theCompilerRefusesACompoundAssignmentToATypeWithoutArithmetic() {
    let main = FunctionDecl(name: "main", position: 0)
    let flag = Variable(name: "flag", isMutable: true, type: .bool, owner: main)
    main.body = [
        .declare(flag, Expr(.boolLiteral(true), type: .bool, position: 0)),
        .compoundAssign(.add, target: Expr(.variable(flag), type: .bool, position: 0), value: Expr(.boolLiteral(false), type: .bool, position: 0), position: 0),
    ]
    refusedOnce(ResolvedProgram(main: main, functions: [main], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: []))
}

@Test func theCompilerRefusesAViewArgumentOfATypeWithoutAKind() {
    let main = FunctionDecl(name: "main", position: 0)
    let root = FunctionDecl(name: "rootView", position: 0)
    root.result = .view
    let argument = Expr(.integerLiteral(1, 1), type: .optional(.int), position: 0)
    root.body = [.returnValue(Expr(.view(api: 0, arguments: [argument]), type: .view, position: 0), position: 0)]
    refusedOnce(ResolvedProgram(main: main, functions: [main, root], typeBindings: [], rootView: root, actionInvoker: nil, rootSetup: nil, buttonAPIs: []))
}

@Test(arguments: [false, true])
func readingAViewTreeWhoseViewArgumentHoldsAStringStopsInsteadOfReadingIt(expectsViews: Bool) throws {
    let expected: TypeRef = expectsViews ? .array(.view) : .view
    let main = FunctionDecl(name: "main", position: 0)
    let root = FunctionDecl(name: "rootView", position: 0)
    root.result = .view
    let impostor = Expr(.stringLiteral("not a view, and long enough to live on the heap"), type: expected, position: 0)
    root.body = [.returnValue(Expr(.view(api: 0, arguments: [impostor]), type: .view, position: 0), position: 0)]
    let resolved = ResolvedProgram(main: main, functions: [main, root], typeBindings: [], rootView: root, actionInvoker: nil, rootSetup: nil, buttonAPIs: [])
    let program = try #require(compile(resolved, map: SourceMap(source: "")).program)
    let machine = Machine(program: program)
    #expect(machine.run() == .completed)
    machine.beginCall(function: try #require(machine.rootViewFunction))
    #expect(machine.run() == .completed)
    _ = machine.takeViewResult()
    #expect(machine.viewTreeProblem == .invalidViewArgument)
    machine.releaseAllValues()
    #expect(machine.heapStatistics.liveObjects == 0)
}

@Test(arguments: [false, true])
func readingAViewTreeWhoseStringOrActionArgumentHoldsAnotherObjectStops(asAction: Bool) throws {
    let main = FunctionDecl(name: "main", position: 0)
    let root = FunctionDecl(name: "rootView", position: 0)
    root.result = .view
    let heldType: TypeRef = asAction ? .string : .array(.int)
    let held = Variable(name: "held", isMutable: false, type: heldType, owner: root)
    let value = asAction
        ? Expr(.stringLiteral("not an action, and long enough to live on the heap"), type: .string, position: 0)
        : Expr(.arrayLiteral([Expr(.integerLiteral(1, 1), type: .int, position: 0)]), type: .array(.int), position: 0)
    let expected: TypeRef = asAction ? .function(parameters: [], result: .void) : .string
    let impostor = Expr(.variable(held), type: expected, position: 0)
    root.body = [
        .declare(held, value),
        .returnValue(Expr(.view(api: 0, arguments: [impostor]), type: .view, position: 0), position: 0),
    ]
    let resolved = ResolvedProgram(main: main, functions: [main, root], typeBindings: [], rootView: root, actionInvoker: nil, rootSetup: nil, buttonAPIs: [])
    let program = try #require(compile(resolved, map: SourceMap(source: "")).program)
    let machine = Machine(program: program)
    #expect(machine.run() == .completed)
    machine.beginCall(function: try #require(machine.rootViewFunction))
    #expect(machine.run() == .completed)
    _ = machine.takeViewResult()
    #expect(machine.viewTreeProblem == .invalidViewArgument)
    machine.releaseAllValues()
    #expect(machine.heapStatistics.liveObjects == 0)
}

@Test func theCompilerRefusesACallToAThrowingFunctionWithoutAnErrorCheck() {
    let callee = FunctionDecl(name: "callee", position: 0)
    callee.isThrowing = true
    callee.result = .int
    callee.body = [.returnValue(Expr(.integerLiteral(1, 1), type: .int, position: 0), position: 0)]
    let call = Expr(.call(callee, []), type: .int, position: 0)
    let compilation = compile(mainCalling(call, functions: [callee]), map: SourceMap(source: ""))
    #expect(compilation.program == nil)
    #expect(compilation.diagnostics.map(\.code) == [.typeMismatch])
}

@Test func printingAnErrorTheResolverFoundCouldNotArriveStopsTheProgram() throws {
    let refusal = Expr(.builtin(.library(.refuseErrorText), []), type: .void, position: 0)
    let compilation = compile(mainCalling(refusal, functions: []), map: SourceMap(source: ""))
    let program = try #require(compilation.program)
    let machine = Machine(program: program)
    guard case .trapped(let trap) = machine.run() else {
        Issue.record("the refusal did not stop the program")
        return
    }
    #expect(trap.reason == .unmatchedErrorText)
}

@Test func theCompilerRefusesAClosureCaptureWithNoValueAsAnInternalError() {
    let elsewhere = FunctionDecl(name: "elsewhere", position: 0)
    let stray = Variable(name: "stray", isMutable: false, type: .int, owner: elsewhere)
    let closure = FunctionDecl(name: "closure", position: 0)
    closure.captures = [stray]
    let main = FunctionDecl(name: "main", position: 0)
    let holder = Variable(name: "make", isMutable: false, type: closure.functionType, owner: main)
    main.body = [.declare(holder, Expr(.closure(closure), type: closure.functionType, position: 0))]
    let compilation = compile(ResolvedProgram(main: main, functions: [main, closure], typeBindings: [], rootView: nil, actionInvoker: nil, rootSetup: nil, buttonAPIs: []), map: SourceMap(source: ""))
    #expect(compilation.program == nil)
    #expect(compilation.diagnostics.map(\.code) == [.internalError])
}
