import EngineDiagnostics
import EngineIR
import SwiftSyntax

struct NavigationPathStack {
    let binding: Expr
    let element: TypeRef
    let caseIndex: Int
}

private let pathAlternative = "bind the path to an array of one Hashable type, as in @State private var path: [Item] = [] and NavigationStack(path: $path)"

extension Resolver {
    func navigationPath(_ call: FunctionCallExprSyntax) throws -> NavigationPathStack? {
        guard let argument = call.arguments.first(where: { $0.label?.text == "path" }) else { return nil }
        guard call.arguments.first?.label?.text == "path" else {
            throw failure(.unsupportedSyntax, at: position(of: argument), item: "NavigationStack arguments", alternative: pathAlternative)
        }
        let binding = try expression(argument.expression)
        let type = solver.shallow(binding.type)
        if solver.isPoisoned(type) { throw ResolveAbort() }
        if case .stateBox(let value) = type, case .variable = solver.shallow(value) { throw ResolveAbort() }
        guard case .stateBox(let value) = type, case .array(let element) = solver.shallow(value) else {
            throw failure(.unsupportedType, at: position(of: argument.expression), item: "NavigationStack path \(text(of: argument.expression)) of type \(solver.describe(type))", alternative: pathAlternative)
        }
        if solver.isPoisoned(element) { throw ResolveAbort() }
        let caseIndex = try navigationEntryCase(for: element, at: position(of: argument.expression))
        return NavigationPathStack(binding: binding, element: solver.shallow(element), caseIndex: caseIndex)
    }

    func pathPush(_ path: NavigationPathStack, binding: Variable, accepted: Variable, at: Int32) -> Expr {
        let navigation = navigationEnvironment
        internalBindingLocals.insert(ObjectIdentifier(binding))
        return navigationClosure(named: "pushOnPath", parameters: [.enumeration(navigation.entry), .int], capturing: [binding, accepted], at: at) { parameters in
            let value = self.navigationLocal(path.element)
            let array = Expr(.bindingValue(Expr(.variable(binding), type: binding.type, position: at)), type: .array(path.element), position: at)
            let append = Expr(.builtin(.arrayAppend, [array, Expr(.variable(value), type: path.element, position: at)]), type: .void, position: at)
            let entry = Expr(.variable(parameters[0]), type: parameters[0].type, position: at)
            let acceptedCases = Expr(.stateValue(Expr(.variable(accepted), type: accepted.type, position: at)), type: .array(.int), position: at)
            let isAccepted = self.isAcceptedEntry(caseIndex: parameters[1], accepted: acceptedCases, at: at)
            return [.ifElse([.pattern(.enumCase(path.caseIndex, [.binding(value)]), entry), .boolean(isAccepted)], then: [.expression(append)], otherwise: [])]
        }
    }

    func pathTruncate(_ path: NavigationPathStack, binding: Variable, at: Int32) -> Expr {
        navigationClosure(named: "truncatePath", parameters: [.int], capturing: [binding], at: at) { parameters in
            let array = { Expr(.bindingValue(Expr(.variable(binding), type: binding.type, position: at)), type: .array(path.element), position: at) }
            let count = Expr(.builtin(.arrayCount, [array()]), type: .int, position: at)
            let isLonger = Expr(.comparison(.greater, count, Expr(.variable(parameters[0]), type: .int, position: at)), type: .bool, position: at)
            let removeLast = Expr(.builtin(.arrayRemoveLast, [array()]), type: path.element, position: at)
            return [.whileLoop([.boolean(isLonger)], body: [.expression(removeLast)], target: JumpTarget())]
        }
    }

    func pathReconciliation(_ path: NavigationPathStack?, binding: Variable?, entries box: Variable, serials serialBox: Variable, at: Int32) -> [Stmt] {
        guard let path, let binding else { return [] }
        internalBindingLocals.insert(ObjectIdentifier(binding))
        let navigation = navigationEnvironment
        let integer = { (value: Int) in Expr(.integerLiteral(value, Double(value)), type: .int, position: at) }
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: at) }
        let entries = { Expr(.stateValue(read(box)), type: navigation.entriesType, position: at) }
        let serials = { Expr(.stateValue(read(serialBox)), type: .array(.int), position: at) }
        let values = navigationLocal(.array(path.element))
        let kept = navigationLocal(.int, isMutable: true)
        let limit = navigationLocal(.int)
        let stored = navigationLocal(path.element)
        let entryCount = { Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at) }
        let valueCount = Expr(.builtin(.arrayCount, [read(values)]), type: .int, position: at)
        let entryAtKept = Expr(.subscriptGet(entries(), read(kept)), type: .enumeration(navigation.entry), position: at)
        let valueAtKept = Expr(.subscriptGet(read(values), read(kept)), type: path.element, position: at)
        let sameValue = Expr(.comparison(.equal, read(stored), valueAtKept), type: .bool, position: at)
        checkEquality(sameValue, operatorName: "==", at: at)
        let matching: [Condition] = [
            .boolean(Expr(.comparison(.less, read(kept), read(limit)), type: .bool, position: at)),
            .pattern(.enumCase(path.caseIndex, [.binding(stored)]), entryAtKept),
            .boolean(sameValue),
        ]
        let isLonger = Expr(.comparison(.greater, entryCount(), read(kept)), type: .bool, position: at)
        let isShorter = Expr(.comparison(.less, entryCount(), valueCount), type: .bool, position: at)
        let nextValue = Expr(.subscriptGet(read(values), entryCount()), type: path.element, position: at)
        let counter = Expr(.variable(navigation.linkCounter), type: .int, position: at)
        return [
            .declare(binding, path.binding),
            .declare(values, Expr(.bindingValue(read(binding)), type: .array(path.element), position: at)),
            .declare(kept, integer(0)),
            .declare(limit, Expr(.builtin(.minimum, [entryCount(), valueCount]), type: .int, position: at)),
            navigationDepthTrap(beyond: valueCount, at: at),
            .whileLoop(matching, body: [.compoundAssign(.add, target: read(kept), value: integer(1), position: at)], target: JumpTarget()),
            .whileLoop([.boolean(isLonger)], body: [
                .expression(Expr(.builtin(.arrayRemoveLast, [entries()]), type: .enumeration(navigation.entry), position: at)),
                .expression(Expr(.builtin(.arrayRemoveLast, [serials()]), type: .int, position: at)),
            ], target: JumpTarget()),
            .whileLoop([.boolean(isShorter)], body: [
                .expression(Expr(.builtin(.arrayAppend, [entries(), Expr(.enumCase(navigation.entry, path.caseIndex, [nextValue]), type: .enumeration(navigation.entry), position: at)]), type: .void, position: at)),
                .compoundAssign(.add, target: counter, value: integer(1), position: at),
                .expression(Expr(.builtin(.arrayAppend, [serials(), Expr(.variable(navigation.linkCounter), type: .int, position: at)]), type: .void, position: at)),
            ], target: JumpTarget()),
        ]
    }
}
