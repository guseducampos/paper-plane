import EngineCompile
import EngineDiagnostics
import EngineIR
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
