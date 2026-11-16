import EngineDiagnostics
import EngineIR
import SwiftSyntax

let computedBindingAPI = -38

let computedBindingAlternative = "pass Binding(get:set:) straight to a control's binding or to a presentation's isPresented: or item:, or bind to @State with $name"

struct ComputedBindingParts {
    let box: Variable
    let commit: Variable
}

extension Resolver {
    func computedBindingSyntax(_ syntax: ExprSyntax) -> FunctionCallExprSyntax? {
        guard importsSwiftUI, let call = syntax.as(FunctionCallExprSyntax.self),
              let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.baseName.text == "Binding",
              nominalType(named: "Binding") == nil, lookup("Binding") == nil,
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              call.arguments.map({ $0.label?.text }) == ["get", "set"] else {
            return nil
        }
        return call
    }

    func computedBindingArguments(of call: FunctionCallExprSyntax, labels: Set<String>? = nil) -> [FunctionCallExprSyntax] {
        call.arguments.compactMap { argument in
            if let labels, !labels.contains(argument.label?.text ?? "") { return nil }
            return computedBindingSyntax(argument.expression)
        }
    }

    func computedBindingSubstitute(_ syntax: ExprSyntax) -> Expr? {
        guard !computedBindingSubstitutes.isEmpty, let make = computedBindingSubstitutes[syntax.id] else { return nil }
        return make()
    }

    func controlWithComputedBinding(_ call: FunctionCallExprSyntax, at: Int32, resolve: () throws -> Expr) throws -> Expr {
        let bindings = computedBindingArguments(of: call)
        guard let binding = bindings.first else { return try resolve() }
        if bindings.count > 1 {
            throw failure(.unsupportedSyntax, at: position(of: bindings[1]), item: "two Binding(get:set:) arguments in one view", alternative: "bind one of them to @State with $name")
        }
        return try withComputedBinding(binding, at: at) { parts in
            let control = try resolve()
            guard case .view(_, let arguments) = control.kind,
                  let index = arguments.firstIndex(where: { argument in
                      if case .variable(let variable)? = argument?.kind { return variable === parts.box }
                      return false
                  }) else {
                throw failure(.unsupportedSyntax, at: position(of: binding), item: "Binding(get:set:) in this view", alternative: computedBindingAlternative)
            }
            let commit = Expr(.variable(parts.commit), type: parts.commit.type, position: at)
            let argumentIndex = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
            return Expr(.view(api: computedBindingAPI, arguments: [control, commit, argumentIndex]), type: .view, position: at)
        }
    }

    func presentationWithComputedBinding(_ call: FunctionCallExprSyntax, at: Int32, resolve: () throws -> Expr) throws -> Expr {
        guard let binding = computedBindingArguments(of: call, labels: ["isPresented", "item"]).first else { return try resolve() }
        return try withComputedBinding(binding, at: at) { parts in
            let saved = activeComputedCommit
            activeComputedCommit = parts.commit
            defer { activeComputedCommit = saved }
            return try resolve()
        }
    }

    private func withComputedBinding(_ call: FunctionCallExprSyntax, at: Int32, build: (ComputedBindingParts) throws -> Expr) throws -> Expr {
        let arguments = Array(call.arguments)
        let bindingAt = position(of: call)
        let firstVariable = solver.variableCount
        let valueType = solver.fresh()
        let getter = try coerce(
            try expression(arguments[0].expression, expected: .function(parameters: [], result: valueType)),
            to: .function(parameters: [], result: valueType),
            syntax: arguments[0].expression
        )
        if solver.isLiteralVariable(valueType) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        let value = solver.shallow(valueType)
        if solver.isPoisoned(value) { throw ResolveAbort() }
        if case .variable = value {
            throw failure(.ambiguous, at: bindingAt, item: "the value type of Binding(get:set:)", alternative: "return a value of a known type from get:")
        }
        let setterType = TypeRef.function(parameters: [value], result: .void)
        let setter = try coerce(try expression(arguments[1].expression, expected: setterType), to: setterType, syntax: arguments[1].expression)
        let local = { (type: TypeRef) in Variable(name: "", isMutable: false, type: type, owner: self.currentFunction) }
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: bindingAt) }
        let getterLocal = local(getter.type)
        let setterLocal = local(setter.type)
        let current = local(value)
        let box = local(.stateBox(value))
        internalBindingLocals.insert(ObjectIdentifier(box))
        let boxValue = { Expr(.stateValue(read(box)), type: value, position: bindingAt) }
        let commitFunction = FunctionDecl(name: "commitBinding", position: bindingAt)
        commitFunction.parent = currentFunction
        commitFunction.result = .void
        box.isCaptured = true
        setterLocal.isCaptured = true
        commitFunction.captures = [box, setterLocal]
        commitFunction.body = [.expression(Expr(.closureCall(read(setterLocal), [boxValue()]), type: .void, position: bindingAt))]
        allFunctions.append(commitFunction)
        let commit = local(commitFunction.functionType)
        var statements: [Stmt] = [
            .declare(getterLocal, getter),
            .declare(setterLocal, setter),
            .declare(current, Expr(.closureCall(read(getterLocal), []), type: value, position: bindingAt)),
            .declare(box, Expr(.stateSlot(index: 0, defaultValue: read(current)), type: box.type, position: bindingAt)),
            .assign(target: boxValue(), value: read(current), position: bindingAt),
            .declare(commit, Expr(.closure(commitFunction), type: commitFunction.functionType, position: bindingAt)),
        ]
        computedBindingSubstitutes[call.id] = { read(box) }
        defer { computedBindingSubstitutes[call.id] = nil }
        let inner = try build(ComputedBindingParts(box: box, commit: commit))
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        statements.append(.assign(target: Expr(.variable(result), type: .view, position: at), value: inner, position: at))
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(statements, result: result), type: .view, position: at)), type: .view, position: at)
    }
}
