import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let changeObserverAPI = -15
private let focusSiteAPI = -16
private let animationObserverAPI = -17
let animationTypeName = "Animation"
private let focusAlternative = "pass $name of a @FocusState property, as in .focused($isFocused) or .focused($field, equals: .email)"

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
        markActionClosure(actionArgument.syntax)
        let action = try coerce(try escapingArgument(actionArgument.syntax, expected: actionType), to: actionType, syntax: actionArgument.syntax)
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
        let setup: [Stmt] = [.declare(observedView, receiver), .declare(current, value), .declare(isInitial, initial), .declare(actionValue, action)]
        return countingChanges(of: current, after: setup, observedAt: observedAt, at: at) { count, previous, current in
            let callback = takesValues ? self.boundCallback(actionValue, [previous, current], at: at) : self.read(actionValue, at)
            return Expr(.view(api: changeObserverAPI, arguments: [self.read(observedView, at), count, self.read(isInitial, at), callback]), type: .view, position: at)
        }
    }

    func animationObserver(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = try eventArguments(call, of: "animation")
        guard arguments.count == 2, let animationArgument = arguments.first, animationArgument.label == nil,
              let observed = arguments.last, observed.label == "value" else {
            throw failure(.unsupportedMember, at: at, item: "arguments of animation", alternative: "write .animation(.easeInOut, value: value)")
        }
        let animation = try optionalAnimation(animationArgument.syntax)
        let value = try expression(observed.syntax)
        let animatedView = local(.view)
        var setup: [Stmt] = [.declare(animatedView, receiver)]
        let animationValue = animation.map { local($0.type) }
        if let animation, let animationValue {
            setup.append(.declare(animationValue, animation))
        }
        let current = local(value.type)
        setup.append(.declare(current, value))
        return countingChanges(of: current, after: setup, observedAt: position(of: observed.syntax), at: at) { count, _, _ in
            Expr(.view(api: animationObserverAPI, arguments: [self.read(animatedView, at), animationValue.map { self.read($0, at) }, count]), type: .view, position: at)
        }
    }

    func optionalAnimation(_ syntax: ExprSyntax) throws -> Expr? {
        if syntax.is(NilLiteralExprSyntax.self) { return nil }
        let type = TypeRef.swiftUIValue(animationTypeName)
        return try coerce(try expression(syntax, expected: type), to: type, syntax: syntax)
    }

    private func countingChanges(
        of current: Variable,
        after setup: [Stmt],
        observedAt: Int32,
        at: Int32,
        node: (_ count: Expr, _ previous: Variable, _ current: Variable) -> Expr
    ) -> Expr {
        let previous = local(current.type)
        let valueBeforeTheChange = local(current.type)
        let built = local(.view, isMutable: true)
        let result = local(.view, isMutable: true)
        let lastValue = { Expr(.stateValue(Expr(.stateSlot(index: 0, defaultValue: self.read(current, at)), type: .stateBox(current.type), position: at)), type: current.type, position: at) }
        let reportedOldValue = { Expr(.stateValue(Expr(.stateSlot(index: 2, defaultValue: self.read(current, at)), type: .stateBox(current.type), position: at)), type: current.type, position: at) }
        let changeCount = { Expr(.stateValue(Expr(.stateSlot(index: 1, defaultValue: Expr(.integerLiteral(0, 0), type: .int, position: at)), type: .stateBox(.int), position: at)), type: .int, position: at) }
        let unchanged = Expr(.comparison(.equal, read(previous, at), read(current, at)), type: .bool, position: at)
        deferredChecks.append(.equality(unchanged, operatorName: "==", position: observedAt))
        let nextCount = Expr(.arithmetic(.add, changeCount(), Expr(.integerLiteral(1, 1), type: .int, position: at)), type: .int, position: at)
        let inScope: [Stmt] = [
            .declare(previous, lastValue()),
            .ifElse(
                [.boolean(Expr(.logicalNot(unchanged), type: .bool, position: at))],
                then: [
                    .assign(target: changeCount(), value: nextCount, position: at),
                    .assign(target: reportedOldValue(), value: read(previous, at), position: at),
                ],
                otherwise: []
            ),
            .assign(target: lastValue(), value: read(current, at), position: at),
            .declare(valueBeforeTheChange, reportedOldValue()),
            .assign(target: read(built, at), value: node(changeCount(), valueBeforeTheChange, current), position: at),
        ]
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        let body = setup + [.assign(target: read(result, at), value: scoped, position: at)]
        return Expr(.viewStatements(body, result: result), type: .view, position: at)
    }

    private func eventArguments(_ call: FunctionCallExprSyntax, of modifier: String = "onChange") throws -> [EventArgument] {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of \(modifier)")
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

    func checkFocusStateTypes() {
        for (field, at) in focusStateFields {
            guard case .stateBox(let value) = field.type, !solver.isPoisoned(value) else { continue }
            switch solver.shallow(value) {
            case .bool:
                continue
            case .optional(let wrapped):
                if isSupportedFocusValue(wrapped) { continue }
                report(.unsupportedType, at: at, item: "@FocusState of type \(solver.describe(value))", alternative: "use Bool, or an optional enum without payloads such as Field?")
            default:
                report(.typeMismatch, at: at, item: "@FocusState of type \(solver.describe(value)), which FocusState cannot create", alternative: "use Bool, or an optional such as Field?")
            }
        }
    }

    private func isSupportedFocusValue(_ type: TypeRef) -> Bool {
        if case .enumeration(let enumeration) = solver.shallow(type) { return !enumeration.hasPayloads }
        return false
    }

    func focusSite(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = try eventArguments(call, of: "focused")
        guard let first = arguments.first, first.label == nil, arguments.count <= 2,
              arguments.count == 1 || arguments.last?.label == "equals" else {
            throw failure(.unsupportedMember, at: at, item: "arguments of focused", alternative: focusAlternative)
        }
        let box = try focusStateProjection(first.syntax)
        guard case .stateBox(let valueType) = box.type else { throw ResolveAbort() }
        let isOptional = if case .optional = solver.shallow(valueType) { true } else { false }
        guard arguments.count == 2, let equals = arguments.last else {
            guard !isOptional else {
                throw failure(.typeMismatch, at: position(of: first.syntax), item: "focused(_:) with an optional focus state", alternative: "write .focused(\(text(of: first.syntax)), equals: value)")
            }
            return focusSiteNode(receiver: receiver, box: box, target: nil, at: at)
        }
        guard isOptional else {
            throw failure(.unsupportedMember, at: position(of: equals.syntax), item: "focused(_:equals:) with a Bool focus state", alternative: "write .focused(\(text(of: first.syntax)))")
        }
        let target = try coerce(try expression(equals.syntax, expected: valueType), to: valueType, syntax: equals.syntax)
        return focusSiteNode(receiver: receiver, box: box, target: target, at: at)
    }

    private func focusStateProjection(_ syntax: ExprSyntax) throws -> Expr {
        guard let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
              reference.baseName.text.hasPrefix("$"), reference.baseName.text.count > 1 else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "argument \(text(of: syntax)) of focused", alternative: focusAlternative)
        }
        let name = String(reference.baseName.text.dropFirst())
        let at = position(of: syntax)
        let projection = try projectedState(name, at: at, allowingFocusState: true)
        guard case .field(let base, let index) = projection.kind, case .structure(let structure) = solver.shallow(base.type),
              structure.fields[index].isFocusState else {
            throw failure(.typeMismatch, at: at, item: "$\(name) passed to focused, which takes a FocusState binding", alternative: "declare \(name) with @FocusState")
        }
        return projection
    }

    private func focusSiteNode(receiver: Expr, box: Expr, target: Expr?, at: Int32) -> Expr {
        guard case .stateBox(let valueType) = box.type else { return receiver }
        let focusedView = local(.view)
        let boxValue = local(box.type)
        internalBindingLocals.insert(ObjectIdentifier(boxValue))
        let targetValue = target.map { local($0.type) }
        let result = local(.view, isMutable: true)
        let current = { Expr(.stateValue(self.read(boxValue, at)), type: valueType, position: at) }
        let isTarget = { () -> Expr in
            guard let targetValue else { return current() }
            let comparison = Expr(.comparison(.equal, current(), self.read(targetValue, at)), type: .bool, position: at)
            self.deferredChecks.append(.equality(comparison, operatorName: "==", position: at))
            return comparison
        }
        let focusedValue = targetValue.map { read($0, at) } ?? Expr(.boolLiteral(true), type: .bool, position: at)
        let onFocus: [Stmt] = [.assign(target: current(), value: focusedValue, position: at)]
        let onBlur: [Stmt]
        if targetValue == nil {
            onBlur = [.assign(target: current(), value: Expr(.boolLiteral(false), type: .bool, position: at), position: at)]
        } else {
            let cleared: [Stmt] = [.assign(target: current(), value: Expr(.nilLiteral, type: valueType, position: at), position: at)]
            onBlur = [.ifElse([.boolean(isTarget())], then: cleared, otherwise: [])]
        }
        let captured = [boxValue] + (targetValue.map { [$0] } ?? [])
        let node = Expr(
            .view(api: focusSiteAPI, arguments: [
                read(focusedView, at),
                isTarget(),
                closure(named: "onFocus", capturing: captured, body: onFocus, at: at),
                closure(named: "onBlur", capturing: captured, body: onBlur, at: at),
            ]),
            type: .view,
            position: at
        )
        var body: [Stmt] = [.declare(focusedView, receiver), .declare(boxValue, box)]
        if let target, let targetValue {
            body.append(.declare(targetValue, target))
        }
        body.append(.assign(target: read(result, at), value: node, position: at))
        return Expr(.viewStatements(body, result: result), type: .view, position: at)
    }

    private func closure(named name: String, capturing captured: [Variable], body: [Stmt], at: Int32) -> Expr {
        let function = FunctionDecl(name: name, position: at)
        function.parent = currentFunction
        function.result = .void
        for variable in captured {
            variable.isCaptured = true
        }
        function.captures = captured
        function.body = body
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

extension Resolver {
    func isDeclared(_ variable: Variable, inside closure: FunctionDecl) -> Bool {
        var function: FunctionDecl? = variable.owner
        while let current = function {
            if current === closure { return true }
            function = current.parent
        }
        return false
    }

    func escapingArgument(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr {
        nextClosureEscapes = syntax.is(ClosureExprSyntax.self)
        defer { nextClosureEscapes = false }
        return try expression(syntax, expected: expected)
    }

    func escapingClosure(_ node: ClosureExprSyntax, expected: TypeRef?) throws -> Expr {
        nextClosureEscapes = true
        defer { nextClosureEscapes = false }
        return try closure(node, expected: expected)
    }

    func escapes(_ parameter: Parameter) -> Bool {
        var type = solver.shallow(parameter.variable.type)
        while case .optional(let wrapped) = type {
            type = solver.shallow(wrapped)
        }
        guard case .function = type else { return false }
        return !nonEscapingParameters.contains(ObjectIdentifier(parameter.variable))
    }

    func isNonEscapingFunctionType(_ syntax: TypeSyntax, resolved type: TypeRef) -> Bool {
        guard case .function = solver.shallow(type) else { return false }
        return !hasEscapingAttribute(syntax)
    }

    private func hasEscapingAttribute(_ syntax: TypeSyntax) -> Bool {
        if let attributed = syntax.as(AttributedTypeSyntax.self) {
            let written = attributed.attributes.contains { $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "escaping" }
            return written || hasEscapingAttribute(attributed.baseType)
        }
        if let tuple = syntax.as(TupleTypeSyntax.self), tuple.elements.count == 1, let element = tuple.elements.first, element.firstName == nil {
            return hasEscapingAttribute(element.type)
        }
        return false
    }

    func rejectEscapingNonEscapingParameter(_ value: Expr, at: Int32, into destination: String) throws {
        if case .optionalWrap(let wrapped) = value.kind {
            return try rejectEscapingNonEscapingParameter(wrapped, at: at, into: destination)
        }
        guard case .variable(let variable) = value.kind, nonEscapingParameters.contains(ObjectIdentifier(variable)) else { return }
        throw failure(.typeMismatch, at: at, item: "non-escaping parameter \(variable.name) kept in \(destination)", alternative: "mark the parameter @escaping, as in \(variable.name): @escaping () -> Void")
    }
}
