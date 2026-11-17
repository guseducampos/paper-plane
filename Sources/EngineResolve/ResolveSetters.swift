import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let setterAlternative = "assign the whole property, as in item.total = value, on a variable, a stored property or self"

extension Resolver {
    func setter(of getter: FunctionDecl) -> FunctionDecl? {
        guard let owner = getter.selfVariable?.type else { return nil }
        return membersTable(of: owner)?.setters[getter.name]
    }

    func setterAssignment(_ operatorName: String, place: Expr, value: FoldedExpr, hasOptionalLinks: Bool, at: Int32) throws -> Stmt? {
        guard case .call(let getter, let arguments) = place.kind, arguments.count == 1, let setter = setter(of: getter) else { return nil }
        let base = arguments[0]
        guard !hasOptionalLinks, isSetterBase(base) else {
            throw failure(.unsupportedSyntax, at: at, item: "assignment through the setter of \(getter.name) here", alternative: setterAlternative)
        }
        try requireAccess(isPrivate: setter.isPrivate, in: base.type, getter.name, at: at)
        try requireMutable(base, at: at, item: getter.name)
        if operatorName == "=" {
            let source = try resolveFolded(value, expected: getter.result)
            let converted = try coerceResolved(source, to: getter.result, at: value.position(using: self))
            return .expression(Expr(.mutatingCall(setter, target: base, [converted]), type: .void, position: at))
        }
        let resolvedOperand = try compoundOperand(operatorName, placeType: getter.result, value: value, at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let operand = locals.variable("$operand", resolvedOperand.type)
        let current = locals.variable("$current", getter.result)
        let change = try compoundStatement(operatorName, place: locals.read(current), operand: locals.read(operand), checkedOperand: resolvedOperand, at: at)
        return .block([
            .declare(operand, resolvedOperand),
            .declare(current, place),
            change,
            .expression(Expr(.mutatingCall(setter, target: base, [locals.read(current)]), type: .void, position: at)),
        ])
    }

    func rejectChangeThroughSetter(_ place: Expr, at: Int32) throws {
        guard case .call(let getter, let arguments) = place.kind, arguments.count == 1, setter(of: getter) != nil else { return }
        throw failure(.unsupportedSyntax, at: at, item: "changing part of the computed property \(getter.name)", alternative: setterAlternative)
    }

    private func isSetterBase(_ expression: Expr) -> Bool {
        switch expression.kind {
        case .variable:
            return true
        case .field(let base, _), .stateValue(let base), .bindingValue(let base):
            return isSetterBase(base)
        default:
            return false
        }
    }
}
