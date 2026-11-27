import EngineDiagnostics
import EngineIR

struct FlowState: Equatable {
    var unassigned: Set<Int>
    var maybeAssigned: Set<Int>
    var isReachable = true
    var definitelyUnassigned: Set<Int> = []

    static let unreachable = FlowState(unassigned: [], maybeAssigned: [], isReachable: false)
}

final class InitializationFlow {
    private let resolver: Resolver
    private let function: FunctionDecl
    private let structure: StructDecl
    private let selfVariable: Variable
    private var breaks: [ObjectIdentifier: [FlowState]] = [:]
    private var continues: [ObjectIdentifier: [FlowState]] = [:]
    private var reported: Set<String> = []
    private var initializingWrites: Set<ObjectIdentifier> = []
    private var observingWrites: Set<ObjectIdentifier> = []
    private let delegationPending = -1

    init(resolver: Resolver, function: FunctionDecl, structure: StructDecl, selfVariable: Variable) {
        self.resolver = resolver
        self.function = function
        self.structure = structure
        self.selfVariable = selfVariable
    }

    func run() {
        let delegates = function.delegatesInitialization
        var required = Set(structure.fields.indices.filter { delegates || !structure.fields[$0].hasDefault })
        if delegates {
            required.insert(delegationPending)
        }
        let end = walk(function.body, FlowState(unassigned: required, maybeAssigned: [], definitelyUnassigned: required))
        if end.isReachable {
            reportUnassigned(end, at: function.position)
        }
        function.initializingWrites = initializingWrites.subtracting(observingWrites)
    }

    private func recordObservedWrite(_ target: Expr, field index: Int, _ state: FlowState) {
        guard structure.isClass, structure.fields[index].observers?.firesForOwnWrites == true else { return }
        if state.definitelyUnassigned.isEmpty {
            observingWrites.insert(ObjectIdentifier(target))
        } else {
            initializingWrites.insert(ObjectIdentifier(target))
        }
    }

    private func report(_ code: DiagnosticCode, at position: Int32, item: String) {
        if reported.insert("\(position):\(item)").inserted {
            resolver.report(code, at: position, item: item)
        }
    }

    private func reportUnassigned(_ state: FlowState, at position: Int32) {
        if state.unassigned.contains(delegationPending) {
            report(.unsupportedSyntax, at: position, item: "self.init must run on every path")
            return
        }
        for index in state.unassigned.sorted() {
            report(.unsupportedSyntax, at: position, item: "initializer must assign '\(structure.fields[index].name)' on every path")
        }
    }

    private func merged(_ states: [FlowState]) -> FlowState {
        let live = states.filter(\.isReachable)
        guard var result = live.first else { return .unreachable }
        for state in live.dropFirst() {
            result.unassigned.formUnion(state.unassigned)
            result.maybeAssigned.formUnion(state.maybeAssigned)
            result.definitelyUnassigned.formIntersection(state.definitelyUnassigned)
        }
        return result
    }

    private func walk(_ statements: [Stmt], _ entry: FlowState) -> FlowState {
        var state = entry
        for statement in statements where state.isReachable {
            state = walk(statement, state)
        }
        return state
    }

    private func walk(_ statement: Stmt, _ state: FlowState) -> FlowState {
        switch statement {
        case .expression(let value), .declare(_, let value):
            read(value, state)
            return state
        case .assign(let target, let value, let position):
            read(value, state)
            return assign(target, state, at: position)
        case .delegateInitialization(_, let value, let position):
            read(value, state)
            return delegate(state, at: position)
        case .compoundAssign(_, let target, let value, _):
            read(value, state)
            read(target, state)
            return state
        case .ifElse(let conditions, let then, let otherwise):
            read(conditions, state)
            switch conditions.literalValue {
            case true?: return walk(then, state)
            case false?: return walk(otherwise, state)
            case nil: return merged([walk(then, state), walk(otherwise, state)])
            }
        case .guardElse(let conditions, let otherwise):
            read(conditions, state)
            _ = walk(otherwise, state)
            return state
        case .whileLoop(let conditions, let body, let target):
            return walkWhile(conditions, body, target, state)
        case .repeatWhile(let body, let condition, let target):
            return walkRepeat(body, condition, target, state)
        case .forRange(_, let lower, let upper, _, let body, let target, _):
            read(lower, state)
            read(upper, state)
            return walkCounted(body, target, state)
        case .forArray(_, let array, let body, let target):
            read(array, state)
            return walkCounted(body, target, state)
        case .switchOver(let subject, let cases, let target):
            return walkSwitch(subject, cases, target, state)
        case .breakTo(let target):
            breaks[ObjectIdentifier(target), default: []].append(state)
            return .unreachable
        case .continueTo(let target):
            continues[ObjectIdentifier(target), default: []].append(state)
            return .unreachable
        case .returnValue(let value, let position):
            if let value {
                read(value, state)
            }
            reportUnassigned(state, at: position)
            return .unreachable
        case .block(let body):
            return walk(body, state)
        case .localFunction:
            return state
        case .optionalChained(let base, _, let body):
            read(base, state)
            return merged([state, walk(body, state)])
        case .throwError(let store):
            _ = walk(store, state)
            return .unreachable
        case .doCatch(let body, let dispatch):
            return merged([walk(body, state), walk(dispatch, state)])
        }
    }

    private func read(_ conditions: [Condition], _ state: FlowState) {
        for condition in conditions {
            condition.expressions.forEach { read($0, state) }
        }
    }

    private func read(_ value: Expr, _ state: FlowState) {
        switch value.kind {
        case .variable(let variable) where variable === selfVariable:
            if structure.isClass {
                report(.unsupportedSyntax, at: value.position, item: "self as a value inside a class initializer; use the object after the initializer returns")
            } else if !state.unassigned.isEmpty {
                report(.unsupportedSyntax, at: value.position, item: "self used before all fields are initialized")
            }
        case .field(let base, let index):
            if case .variable(let variable) = base.kind, variable === selfVariable {
                if state.unassigned.contains(index) {
                    report(.unsupportedSyntax, at: value.position, item: "'\(structure.fields[index].name)' read before it is initialized")
                }
            } else {
                read(base, state)
            }
        default:
            for child in value.children {
                read(child, state)
            }
        }
    }

    private func assign(_ target: Expr, _ state: FlowState, at position: Int32) -> FlowState {
        switch target.kind {
        case .variable(let variable) where variable === selfVariable:
            return assignWholeSelf(state, at: position)
        case .field(let base, let index):
            if case .variable(let variable) = base.kind, variable === selfVariable {
                recordObservedWrite(target, field: index, state)
                return assignField(index, state, at: position)
            }
        default:
            break
        }
        read(target, state)
        return state
    }

    private func delegate(_ state: FlowState, at position: Int32) -> FlowState {
        if !state.maybeAssigned.isEmpty {
            report(.unsupportedSyntax, at: position, item: "self.init must run exactly once, before any field is assigned")
        }
        return FlowState(unassigned: [], maybeAssigned: Set(structure.fields.indices).union([delegationPending]))
    }

    private func assignWholeSelf(_ state: FlowState, at position: Int32) -> FlowState {
        if state.unassigned.contains(delegationPending) {
            report(.unsupportedSyntax, at: position, item: "self assigned before self.init")
        }
        for (index, field) in structure.fields.enumerated() where !field.isMutable {
            if field.hasDefault || state.maybeAssigned.contains(index) {
                report(.immutableAssignment, at: position, item: "'\(field.name)' may only be initialized once")
            }
        }
        return FlowState(unassigned: [], maybeAssigned: state.maybeAssigned.union(structure.fields.indices))
    }

    private func assignField(_ index: Int, _ state: FlowState, at position: Int32) -> FlowState {
        let field = structure.fields[index]
        if state.unassigned.contains(delegationPending) {
            report(.unsupportedSyntax, at: position, item: "'\(field.name)' assigned before self.init")
        }
        if !field.isMutable, field.hasDefault || state.maybeAssigned.contains(index) {
            report(.immutableAssignment, at: position, item: "'\(field.name)' may only be initialized once")
        }
        var next = state
        next.unassigned.remove(index)
        next.definitelyUnassigned.remove(index)
        next.maybeAssigned.insert(index)
        return next
    }

    private func walkCounted(_ body: [Stmt], _ target: JumpTarget, _ entry: FlowState) -> FlowState {
        let (head, exits) = fixedPoint(target, entry) { walk(body, $0) }
        return merged([head] + exits)
    }

    private func walkWhile(_ conditions: [Condition], _ body: [Stmt], _ target: JumpTarget, _ entry: FlowState) -> FlowState {
        if conditions.literalValue == false {
            return entry
        }
        let (head, exits) = fixedPoint(target, entry) { state in
            read(conditions, state)
            return walk(body, state)
        }
        return merged(conditions.literalValue == true ? exits : [head] + exits)
    }

    private func walkRepeat(_ body: [Stmt], _ condition: Expr, _ target: JumpTarget, _ entry: FlowState) -> FlowState {
        let key = ObjectIdentifier(target)
        var exit = FlowState.unreachable
        let (_, exits) = fixedPoint(target, entry) { state in
            let end = walk(body, state)
            let beforeCondition = merged([end] + (continues[key] ?? []))
            continues[key] = []
            if beforeCondition.isReachable {
                read(condition, beforeCondition)
            }
            exit = beforeCondition
            return condition.literalValue == false ? .unreachable : beforeCondition
        }
        return merged(condition.literalValue == true ? exits : [exit] + exits)
    }

    private func fixedPoint(
        _ target: JumpTarget,
        _ entry: FlowState,
        _ iteration: (FlowState) -> FlowState
    ) -> (head: FlowState, exits: [FlowState]) {
        let key = ObjectIdentifier(target)
        var head = entry
        while true {
            breaks[key] = []
            continues[key] = []
            let end = iteration(head)
            let next = merged([entry, end] + (continues[key] ?? []))
            if next == head {
                return (head, breaks[key] ?? [])
            }
            head = next
        }
    }

    private func walkSwitch(_ subject: Expr, _ cases: [SwitchCase], _ target: JumpTarget, _ state: FlowState) -> FlowState {
        read(subject, state)
        let key = ObjectIdentifier(target)
        breaks[key] = []
        var ends: [FlowState] = []
        for switchCase in cases {
            for pattern in switchCase.patterns {
                read(pattern, state)
            }
            if let condition = switchCase.guardCondition {
                read(condition, state)
            }
            ends.append(walk(switchCase.body, state))
        }
        return merged(ends + (breaks[key] ?? []))
    }

    private func read(_ pattern: Pattern, _ state: FlowState) {
        switch pattern {
        case .value(let value):
            read(value, state)
        case .range(let lower, let upper, _):
            read(lower, state)
            read(upper, state)
        case .enumCase(_, let payload):
            for subpattern in payload {
                read(subpattern, state)
            }
        case .optionalSome(let wrapped):
            read(wrapped, state)
        case .wildcard, .binding, .optionalNone:
            break
        }
    }
}
