import EngineBytecode
import EngineIR

struct ObservedWrite {
    let observers: PropertyObservers
    let owner: ObservedOwner
}

enum ObservedOwner {
    case value(Place, layout: Layout, offset: Layout)
    case object(reference: Int, offset: Layout, access: SlotAccess)
    case refused(item: String, alternative: String)
}

enum ObserverFiring {
    case none
    case fires(PropertyObservers)
    case refused(PropertyObservers, item: String, alternative: String)
}

private enum ObserverReceiver {
    case value(Slots, layout: Layout)
    case object(reference: Int)
}

extension FunctionEmitter {
    func firingObservers(of structure: StructDecl, field index: Int, base: Expr, write: Expr) -> ObserverFiring {
        guard index < structure.fields.count, let observers = structure.fields[index].observers else { return .none }
        let field = structure.fields[index]
        let isOwnWrite = function.selfVariable.map { selfRoot(of: base) === $0 } ?? false
        if isOwnWrite, isInitializer {
            guard observers.firesForOwnWrites, !function.initializingWrites.contains(ObjectIdentifier(write)) else { return .none }
            return .refused(
                observers,
                item: "a change to \(field.name) inside the initializer of an @Observable class once every stored property has a value, which runs its willSet or didSet in Swift",
                alternative: "assign \(field.name) before the other properties are all set, or change it on the object after creating it"
            )
        }
        if structure.isObjectStorage, !isStateValue(base) {
            return .refused(observers, item: "a change to \(field.name), which has willSet or didSet, through a copy of an object's storage", alternative: "change it on the object itself")
        }
        return isOwnWrite && function.observedField === field && !observers.firesForOwnWrites ? .none : .fires(observers)
    }

    private func isStateValue(_ base: Expr) -> Bool {
        if case .stateValue = base.kind { return true }
        return false
    }

    private func selfRoot(of base: Expr) -> Variable? {
        switch base.kind {
        case .variable(let variable): variable
        case .stateValue(let inner): if case .variable(let variable) = inner.kind { variable } else { nil }
        default: nil
        }
    }

    func observedPlace(_ plain: Place, _ firing: ObserverFiring, owner: () -> ObservedOwner) -> Place {
        switch firing {
        case .none: plain
        case .fires(let observers): .observed(plain, ObservedWrite(observers: observers, owner: owner()))
        case .refused(let observers, let item, let alternative): .observed(plain, ObservedWrite(observers: observers, owner: .refused(item: item, alternative: alternative)))
        }
    }

    func observedObjectField(reference: Int, offset: Layout, access: SlotAccess, firing: ObserverFiring) -> Place {
        observedPlace(.boxField(reference, offset: offset, access: access, isState: false), firing) {
            .object(reference: reference, offset: offset, access: access)
        }
    }

    @inline(never)
    func withObservedAccess(_ plain: Place, _ write: ObservedWrite, layout: Layout, spansUserCode: Bool, _ body: (Slots) -> Void) {
        switch write.owner {
        case .refused(let item, let alternative):
            module.report(.unsupportedSyntax, at: currentPosition, item: item, alternative: alternative)
            withAccess(plain, layout: layout, spansUserCode: spansUserCode, body)
        case .value(let owner, let ownerLayout, let offset):
            withAccess(owner, layout: ownerLayout, spansUserCode: true) { ownerSlots in
                let receiver = ObserverReceiver.value(ownerSlots, layout: ownerLayout)
                let storage = ownerSlots.advanced(by: offset)
                if write.observers.modifiesInPlace {
                    let failure = abandonedChangeFlag
                    body(storage)
                    emitInPlaceDidSet(write.observers, on: receiver, layout: layout, unlessFailed: failure)
                    return
                }
                let changed = allocate(layout)
                moveSlots(from: storage, to: changed, layout: layout, consuming: false)
                body(changed)
                let oldValue = copyOldValue(write.observers, layout: layout) { moveSlots(from: storage, to: $0, layout: layout, consuming: false) }
                emitWillSet(write.observers, on: receiver, newValue: changed, layout: layout)
                moveSlots(from: changed, to: storage, layout: layout, consuming: true)
                emitDidSet(write.observers, on: receiver, oldValue: oldValue, layout: layout)
            }
        case .object(let reference, let offset, let access):
            let receiver = ObserverReceiver.object(reference: reference)
            if write.observers.modifiesInPlace {
                let failure = abandonedChangeFlag
                withAccess(.boxField(reference, offset: offset, access: access, isState: false), layout: layout, spansUserCode: spansUserCode, body)
                emitInPlaceDidSet(write.observers, on: receiver, layout: layout, unlessFailed: failure)
                return
            }
            let changed = allocate(layout)
            loadBoxField(reference, offset: offset, into: changed, layout: layout, taking: false)
            body(changed)
            let oldValue = copyOldValue(write.observers, layout: layout) { loadBoxField(reference, offset: offset, into: $0, layout: layout, taking: false) }
            emitWillSet(write.observers, on: receiver, newValue: changed, layout: layout)
            storeBoxField(reference, offset: offset, from: changed, layout: layout)
            emitDidSet(write.observers, on: receiver, oldValue: oldValue, layout: layout)
        }
    }

    private func copyOldValue(_ observers: PropertyObservers, layout: Layout, _ load: (Slots) -> Void) -> Slots? {
        guard observers.didSetFunction != nil, observers.didSetReadsOldValue else { return nil }
        let oldValue = allocate(layout)
        load(oldValue)
        return oldValue
    }

    private func emitWillSet(_ observers: PropertyObservers, on receiver: ObserverReceiver, newValue: Slots, layout: Layout) {
        guard let willSet = observers.willSetFunction else { return }
        let argument = allocate(layout)
        moveSlots(from: newValue, to: argument, layout: layout, consuming: false)
        emitObserverCall(willSet, on: receiver, argument: argument, layout: layout)
    }

    private func emitInPlaceDidSet(_ observers: PropertyObservers, on receiver: ObserverReceiver, layout: Layout, unlessFailed failure: Int?) {
        guard let failure, !observers.firesForOwnWrites else {
            emitDidSet(observers, on: receiver, oldValue: nil, layout: layout)
            return
        }
        let abandoned = emitJump(.jumpIfTrue, failure)
        emitDidSet(observers, on: receiver, oldValue: nil, layout: layout)
        patch(abandoned)
    }

    private func emitDidSet(_ observers: PropertyObservers, on receiver: ObserverReceiver, oldValue: Slots?, layout: Layout) {
        guard let didSet = observers.didSetFunction else { return }
        emitObserverCall(didSet, on: receiver, argument: oldValue, layout: layout)
    }

    private func emitObserverCall(_ observer: FunctionDecl, on receiver: ObserverReceiver, argument: Slots?, layout: Layout) {
        let position = currentPosition
        let window: Slots
        switch receiver {
        case .value(let slots, let ownerLayout):
            window = allocate(ownerLayout)
            moveSlots(from: slots, to: window, layout: ownerLayout, consuming: true)
        case .object(let reference):
            window = allocate(.refSlot)
            emitOp(.moveRef, window.ref, reference)
        }
        if let argument {
            moveSlots(from: argument, to: allocate(layout), layout: layout, consuming: true)
        }
        currentPosition = position
        emitOp(.call, module.index(of: observer), window.raw, window.ref)
        rawTop = window.raw
        refTop = window.ref
        if case .value(let slots, let ownerLayout) = receiver {
            let returned = allocate(ownerLayout)
            moveSlots(from: returned, to: slots, layout: ownerLayout, consuming: true)
            rawTop = window.raw
            refTop = window.ref
        }
    }

    func runsObservers(_ place: Place) -> Bool {
        switch place {
        case .observed(let plain, let write):
            if case .refused = write.owner { return runsObservers(plain) }
            return true
        case .member(let base, _, _), .element(let base, _), .unwrapped(let base, _), .tracked(let base, _, _):
            return runsObservers(base)
        case .registers, .box, .boxField, .binding, .global:
            return false
        }
    }

    func holdPendingError() -> PendingError? {
        guard let registers = module.resolved.errorRegisters else { return nil }
        let flag = Variable(name: "", isMutable: true, type: registers.flag.type, owner: function)
        let value = Variable(name: "", isMutable: true, type: registers.value.type, owner: function)
        let flagSlots = allocate(layout(ofType: registers.flag.type))
        bind(flag, to: flagSlots)
        bind(value, to: allocate(layout(ofType: registers.value.type)))
        return PendingError(registers: registers, saved: (flag, value), flag: flagSlots.raw)
    }

    func setAside(_ pending: PendingError) {
        withTemporaries {
            emitAssignment(read(pending.saved.flag), read(pending.registers.flag))
            emitAssignment(read(pending.saved.value), read(pending.registers.value))
            emitAssignment(read(pending.registers.flag), Expr(.boolLiteral(false), type: pending.registers.flag.type, position: currentPosition))
            emitAssignment(read(pending.registers.value), Expr(.nilLiteral, type: pending.registers.value.type, position: currentPosition))
        }
    }

    func restore(_ pending: PendingError) {
        withTemporaries {
            emitAssignment(read(pending.registers.value), read(pending.saved.value))
            emitAssignment(read(pending.registers.flag), read(pending.saved.flag))
        }
    }

    private func read(_ variable: Variable) -> Expr {
        Expr(.variable(variable), type: variable.type, position: currentPosition)
    }

    private func layout(ofType type: TypeRef) -> Layout {
        module.layouts.layout(of: type)
    }
}

struct PendingError {
    let registers: (flag: Variable, value: Variable)
    let saved: (flag: Variable, value: Variable)
    let flag: Int
}
