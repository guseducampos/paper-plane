import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let changeObserverAPI = -15

private struct EventArgument {
    let label: String?
    let syntax: ExprSyntax
}

extension Resolver {
    func changeObserver(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = try eventArguments(call)
        guard let observed = arguments.first, observed.label == "of" else {
            throw failure(.unsupportedMember, at: at, item: "onChange without of:", alternative: "write .onChange(of: value) { oldValue, newValue in }")
        }
        var rest = arguments.dropFirst()
        var initial = Expr(.boolLiteral(false), type: .bool, position: at)
        if let next = rest.first, next.label == "initial" {
            initial = try coerce(try expression(next.syntax, expected: .bool), to: .bool, syntax: next.syntax)
            rest = rest.dropFirst()
        }
        guard rest.count == 1, let actionArgument = rest.first, actionArgument.label == nil else {
            if let perform = rest.first(where: { $0.label == "perform" }) {
                throw failure(
                    .unsupportedMember,
                    at: position(of: perform.syntax),
                    item: "onChange(of:perform:), which SwiftUI deprecates",
                    alternative: "write .onChange(of: value) { oldValue, newValue in } or .onChange(of: value) { }"
                )
            }
            throw failure(.unsupportedMember, at: at, item: "arguments of onChange", alternative: "write .onChange(of: value, initial: true) { oldValue, newValue in }")
        }
        let value = try expression(observed.syntax)
        let takesValues = try changeActionTakesValues(actionArgument.syntax)
        let actionType = TypeRef.function(parameters: takesValues ? [value.type, value.type] : [], result: .void)
        let action = try coerce(try expression(actionArgument.syntax, expected: actionType), to: actionType, syntax: actionArgument.syntax)
        if case .variable(let variable) = action.kind, nonEscapingParameters.contains(ObjectIdentifier(variable)) {
            throw failure(.typeMismatch, at: position(of: actionArgument.syntax), item: "non-escaping parameter \(variable.name) passed to onChange, which keeps it", alternative: "mark the parameter @escaping")
        }
        return changeObserverNode(receiver: receiver, value: value, initial: initial, action: action, takesValues: takesValues, observedAt: position(of: observed.syntax), at: at)
    }

    private func changeObserverNode(receiver: Expr, value: Expr, initial: Expr, action: Expr, takesValues: Bool, observedAt: Int32, at: Int32) -> Expr {
        let observedView = local(.view)
        let current = local(value.type)
        let isInitial = local(.bool)
        let actionValue = local(action.type)
        let previous = local(value.type)
        let node = local(.view, isMutable: true)
        let result = local(.view, isMutable: true)
        let lastValue = { Expr(.stateValue(Expr(.stateSlot(index: 0, defaultValue: self.read(current, at)), type: .stateBox(value.type), position: at)), type: value.type, position: at) }
        let changeCount = { Expr(.stateValue(Expr(.stateSlot(index: 1, defaultValue: Expr(.integerLiteral(0, 0), type: .int, position: at)), type: .stateBox(.int), position: at)), type: .int, position: at) }
        let unchanged = Expr(.comparison(.equal, read(previous, at), read(current, at)), type: .bool, position: at)
        deferredChecks.append(.equality(unchanged, operatorName: "==", position: observedAt))
        let nextCount = Expr(.arithmetic(.add, changeCount(), Expr(.integerLiteral(1, 1), type: .int, position: at)), type: .int, position: at)
        let callback = takesValues ? boundCallback(actionValue, [previous, current], at: at) : read(actionValue, at)
        let observer = Expr(.view(api: changeObserverAPI, arguments: [read(observedView, at), changeCount(), read(isInitial, at), callback]), type: .view, position: at)
        let inScope: [Stmt] = [
            .declare(previous, lastValue()),
            .ifElse(
                [.boolean(Expr(.logicalNot(unchanged), type: .bool, position: at))],
                then: [.assign(target: changeCount(), value: nextCount, position: at)],
                otherwise: []
            ),
            .assign(target: lastValue(), value: read(current, at), position: at),
            .assign(target: read(node, at), value: observer, position: at),
        ]
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: node), type: .view, position: at)), type: .view, position: at)
        let body: [Stmt] = [
            .declare(observedView, receiver),
            .declare(current, value),
            .declare(isInitial, initial),
            .declare(actionValue, action),
            .assign(target: read(result, at), value: scoped, position: at),
        ]
        return Expr(.viewStatements(body, result: result), type: .view, position: at)
    }

    private func eventArguments(_ call: FunctionCallExprSyntax) throws -> [EventArgument] {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of onChange")
        }
        var arguments = call.arguments.map { EventArgument(label: $0.label?.text, syntax: $0.expression) }
        if let trailing = call.trailingClosure {
            arguments.append(EventArgument(label: nil, syntax: ExprSyntax(trailing)))
        }
        return arguments
    }

    private func changeActionTakesValues(_ syntax: ExprSyntax) throws -> Bool {
        if let closure = syntax.as(ClosureExprSyntax.self) {
            let count = closureParameterCount(closure)
            guard count == 0 || count == 2 else {
                throw failure(
                    .unsupportedMember,
                    at: position(of: syntax),
                    item: "onChange action with \(count) parameter\(count == 1 ? "" : "s")",
                    alternative: "take no parameters or two, as in { oldValue, newValue in }"
                )
            }
            return count == 2
        }
        let resolved = try expression(syntax)
        guard case .function(let parameters, _) = solver.shallow(resolved.type), parameters.count == 0 || parameters.count == 2 else {
            throw failure(.unsupportedMember, at: position(of: syntax), item: "onChange action \(text(of: syntax))", alternative: "pass a closure that takes no parameters or two")
        }
        return parameters.count == 2
    }

    private func closureParameterCount(_ closure: ClosureExprSyntax) -> Int {
        switch closure.signature?.parameterClause {
        case .simpleInput(let names)?: names.count
        case .parameterClause(let clause)?: clause.parameters.count
        case nil: 0
        }
    }

    private func boundCallback(_ action: Variable, _ values: [Variable], at: Int32) -> Expr {
        let function = FunctionDecl(name: "onChange", position: at)
        function.parent = currentFunction
        function.result = .void
        var captured: [Variable] = []
        for variable in [action] + values where !captured.contains(where: { $0 === variable }) {
            variable.isCaptured = true
            captured.append(variable)
        }
        function.captures = captured
        let call = Expr(.closureCall(read(action, at), values.map { read($0, at) }), type: .void, position: at)
        function.body = [.expression(call)]
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func local(_ type: TypeRef, isMutable: Bool = false) -> Variable {
        Variable(name: "", isMutable: isMutable, type: type, owner: currentFunction)
    }

    private func read(_ variable: Variable, _ at: Int32) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }
}
