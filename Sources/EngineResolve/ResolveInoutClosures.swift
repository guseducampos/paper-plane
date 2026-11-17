import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let inoutAlternative = "take a closure of type (inout Value) -> Void and call it with change(&value), or return the changed value from the closure"

extension Resolver {
    func inoutFunctionType(_ node: FunctionTypeSyntax) throws -> TypeRef? {
        let marked = node.parameters.filter { isInoutParameter($0.type) }
        guard !marked.isEmpty else { return nil }
        guard node.parameters.count == 1, let parameter = node.parameters.first, parameter.firstName == nil,
              let attributed = parameter.type.as(AttributedTypeSyntax.self) else {
            throw failure(.unsupportedSyntax, at: position(of: node), item: "function type \(text(of: node)) with inout parameters", alternative: inoutAlternative)
        }
        let value = try resolveType(attributed.baseType)
        let result = try resolveType(node.returnClause.type)
        guard solver.unify(result, .void) else {
            throw failure(.unsupportedSyntax, at: position(of: node.returnClause), item: "function type with an inout parameter that returns a value", alternative: inoutAlternative)
        }
        return .function(parameters: [value, .structure(solver.inoutMarker)], result: value)
    }

    private func isInoutParameter(_ type: TypeSyntax) -> Bool {
        guard let attributed = type.as(AttributedTypeSyntax.self), attributed.attributes.isEmpty, attributed.specifiers.count == 1 else { return false }
        return attributed.specifiers.first.map { text(of: $0) == "inout" } ?? false
    }

    func inoutValueType(parameters: [TypeRef], result: TypeRef) -> TypeRef? {
        guard parameters.count == 2, solver.isInoutMarker(parameters[1]) else { return nil }
        return result
    }

    func rejectInoutCaptures(in node: ClosureExprSyntax) throws {
        var names: [String] = []
        switch node.signature?.parameterClause {
        case .simpleInput(let list):
            names = list.map(\.name.text)
        case .parameterClause(let clause):
            if let typed = clause.parameters.first(where: { $0.type != nil }) {
                throw failure(.unsupportedSyntax, at: position(of: typed), item: "a written type for an inout closure parameter", alternative: "leave the type out, as in { item in item.done = true }")
            }
            names = clause.parameters.map { $0.secondName?.text ?? $0.firstName.text }
        case nil:
            names = []
        }
        for name in names {
            if let capture = accumulatorCapture(name, in: node) {
                throw failure(
                    .unsupportedSyntax,
                    at: position(of: capture),
                    item: "a closure or local function that captures the inout parameter \(name)",
                    alternative: "change \(name) directly in the closure"
                )
            }
        }
    }

    func finishInoutClosure(_ function: FunctionDecl, value: TypeRef, at: Int32) {
        guard let parameter = function.parameters.first?.variable else { return }
        let marker = Variable(name: "inout.marker", isMutable: false, type: .structure(solver.inoutMarker), owner: function)
        function.parameters.append(Parameter(label: nil, variable: marker, defaultValue: nil))
        function.result = value
        let changed = Expr(.variable(parameter), type: value, position: at)
        function.body = returningValue(function.body, changed) + [.returnValue(changed, position: at)]
    }

    private func returningValue(_ body: [Stmt], _ changed: Expr) -> [Stmt] {
        body.map { returningValue($0, changed) }
    }

    private func returningValue(_ statement: Stmt, _ changed: Expr) -> Stmt {
        switch statement {
        case .returnValue(nil, let position):
            return .returnValue(changed, position: position)
        case .returnValue(let value?, let position) where solver.shallow(value.type) == .void:
            return .block([.expression(value), .returnValue(changed, position: position)])
        case .ifElse(let conditions, let then, let otherwise):
            return .ifElse(conditions, then: returningValue(then, changed), otherwise: returningValue(otherwise, changed))
        case .guardElse(let conditions, let otherwise):
            return .guardElse(conditions, otherwise: returningValue(otherwise, changed))
        case .whileLoop(let conditions, let body, let target):
            return .whileLoop(conditions, body: returningValue(body, changed), target: target)
        case .repeatWhile(let body, let condition, let target):
            return .repeatWhile(body: returningValue(body, changed), condition: condition, target: target)
        case .forRange(let variable, let lower, let upper, let inclusive, let body, let target, let position):
            return .forRange(variable, lower: lower, upper: upper, inclusive: inclusive, body: returningValue(body, changed), target: target, position: position)
        case .forArray(let variable, let array, let body, let target):
            return .forArray(variable, array: array, body: returningValue(body, changed), target: target)
        case .switchOver(let subject, let cases, let target):
            let rewritten = cases.map { SwitchCase(patterns: $0.patterns, guardCondition: $0.guardCondition, body: returningValue($0.body, changed)) }
            return .switchOver(subject, rewritten, target: target)
        case .block(let body):
            return .block(returningValue(body, changed))
        case .optionalChained(let base, let binding, let body):
            return .optionalChained(base: base, binding: binding, body: returningValue(body, changed))
        case .doCatch(let body, let dispatch):
            return .doCatch(body: returningValue(body, changed), dispatch: returningValue(dispatch, changed))
        case .throwError(let inner):
            return .throwError(returningValue(inner, changed))
        case .expression, .declare, .assign, .delegateInitialization, .compoundAssign, .breakTo, .continueTo, .returnValue, .localFunction:
            return statement
        }
    }

    func inoutClosureCall(_ callee: Expr, value: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil,
              let reference = argument.value.as(InOutExprSyntax.self) else {
            throw failure(.wrongArguments, at: at, item: "a call to an (inout \(solver.describe(value))) -> Void closure without one &value argument", alternative: "write change(&value)")
        }
        let root = reference.expression
        let context = OptionalChainContext(root: root)
        chain = context
        resolvingAssignmentTarget = true
        let resolvedPlace = Result { try expression(root) }
        resolvingAssignmentTarget = false
        chain = nil
        let place = try resolvedPlace.get()
        guard context.links.isEmpty else {
            throw failure(.unsupportedSyntax, at: position(of: root), item: "an optional chain passed as inout", alternative: "unwrap it first with if let and pass a variable")
        }
        guard solver.unify(place.type, value) else {
            throw failure(.typeMismatch, at: position(of: root), item: "&\(text(of: root)) of type \(solver.describe(place.type)) where \(solver.describe(value)) is expected")
        }
        if let rewritten = try dictionaryElementPlace(place, at: at) {
            try checkExclusiveAccess(rewritten, in: [callee], at: at)
            let locals = LoopLocals(resolver: self, at: at)
            let held = locals.variable("$argument", callee.type, mutable: false)
            let finished = locals.variable("", .void)
            let call = Expr(.mutatingCall(inoutApplier(for: value), target: rewritten.place, [locals.read(held)]), type: .void, position: at)
            let statements = [.declare(held, callee)] + rewritten.keyStatements + rewritten.insertion + [locals.assign(finished, call)]
            return locals.value(statements, result: finished)
        }
        if dictionaryReads[ObjectIdentifier(place)] != nil {
            throw failure(.unsupportedSyntax, at: position(of: root), item: "a dictionary value passed as inout through its optional", alternative: "pass dict[key, default: value]")
        }
        try requireMutable(place, at: position(of: root), item: text(of: root))
        let locals = LoopLocals(resolver: self, at: at)
        let held = locals.variable("$argument", callee.type, mutable: false)
        let finished = locals.variable("", .void)
        let call = Expr(.mutatingCall(inoutApplier(for: value), target: place, [locals.read(held)]), type: .void, position: at)
        return locals.value([.declare(held, callee), locals.assign(finished, call)], result: finished)
    }

    private func inoutApplier(for value: TypeRef) -> FunctionDecl {
        let key = solver.shallow(value)
        if let existing = inoutAppliers[key] { return existing }
        let function = FunctionDecl(name: "inout.apply", position: 0)
        function.parent = main
        let selfVariable = Variable(name: "self", isMutable: true, type: value, owner: function)
        function.selfVariable = selfVariable
        function.isMutating = true
        let closureType = TypeRef.function(parameters: [value, .structure(solver.inoutMarker)], result: value)
        let change = Variable(name: "change", isMutable: false, type: closureType, owner: function)
        function.parameters = [Parameter(label: nil, variable: change, defaultValue: nil)]
        function.result = .void
        let current = Expr(.variable(selfVariable), type: value, position: 0)
        let marker = Expr(.structInit(solver.inoutMarker, []), type: .structure(solver.inoutMarker), position: 0)
        let changed = Expr(.closureCall(Expr(.variable(change), type: closureType, position: 0), [current, marker]), type: value, position: 0)
        function.body = [.assign(target: current, value: changed, position: 0)]
        allFunctions.append(function)
        inoutAppliers[key] = function
        return function
    }
}
