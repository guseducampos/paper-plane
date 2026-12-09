import EngineBytecode
import EngineIR

indirect enum Place {
    case registers(Slots)
    case box(Int, isState: Bool)
    case boxField(Int, offset: Layout, access: SlotAccess, isState: Bool)
    case binding(Int)
    case global(Variable)
    case member(Place, base: Layout, offset: Layout)
    case element(Place, index: Int)
    case unwrapped(Place, base: Layout)
    case observed(Place, ObservedWrite)
    case tracked(Place, storage: Int, setsAfterUserCode: Bool)
}

struct SlotAccess {
    let raw: UInt32
    let ref: UInt32

    static let whole = SlotAccess(raw: .max, ref: .max)

    static func field(at offset: Layout, size: Layout, in storage: Layout) -> SlotAccess {
        guard storage.raw <= 32, storage.ref <= 32 else { return .whole }
        return SlotAccess(raw: bits(offset.raw, size.raw), ref: bits(offset.ref, size.ref))
    }

    private static func bits(_ start: Int, _ count: Int) -> UInt32 {
        (start..<(start + count)).reduce(0) { $0 | (1 << UInt32($1)) }
    }
}

struct StoragePath {
    let root: Variable
    var fields: [Int]
    var indices: [Expr]
    var isSealed = false

    func extended(by field: Int) -> StoragePath {
        guard !isSealed else { return self }
        var path = self
        path.fields.append(field)
        return path
    }

    func sealed(adding index: Expr? = nil) -> StoragePath {
        var path = self
        path.isSealed = true
        if let index { path.indices.append(index) }
        return path
    }

    func overlaps(_ other: StoragePath) -> Bool {
        if root.isFileScope ? !root.isGlobal : root.isCaptured { return true }
        return other.fields.starts(with: fields) || fields.starts(with: other.fields)
    }
}

extension FunctionEmitter {
    func preparePlace(_ expression: Expr, stableIndices: Bool) -> Place {
        switch expression.kind {
        case .variable(let variable):
            if variable.isGlobal { return .global(variable) }
            switch locals[ObjectIdentifier(variable)] {
            case .boxed(let box): return .box(box, isState: false)
            case .slots(let slots): return .registers(slots)
            case nil: return .registers(Slots(raw: 0, ref: 0))
            }
        case .field(let base, let index):
            guard case .structure(let structure) = resolved(base.type) else {
                return preparePlace(base, stableIndices: stableIndices)
            }
            let firing = firingObservers(of: structure, field: index, base: base, write: expression)
            if case .stateValue(let box) = base.kind {
                let offset = module.layouts.fieldOffset(structure, index)
                let reference = operand(box).ref
                guard structure.isObjectStorage else {
                    let trackedBox = Place.tracked(.box(reference, isState: true), storage: reference, setsAfterUserCode: true)
                    guard case .none = firing else {
                        return observedPlace(.boxField(reference, offset: offset, access: .whole, isState: true), firing) {
                            .value(trackedBox, layout: layout(of: base), offset: offset)
                        }
                    }
                    return .tracked(.boxField(reference, offset: offset, access: .whole, isState: true), storage: reference, setsAfterUserCode: true)
                }
                let access = SlotAccess.field(at: offset, size: layout(of: expression), in: module.layouts.storageSize(structure))
                return trackedIfObserved(observedObjectField(reference: reference, offset: offset, access: access, firing: firing), structure, reference)
            }
            if structure.isClass {
                let offset = module.layouts.fieldOffset(structure, index)
                let access = SlotAccess.field(at: offset, size: layout(of: expression), in: module.layouts.storageSize(structure))
                let reference = operand(base).ref
                return trackedIfObserved(observedObjectField(reference: reference, offset: offset, access: access, firing: firing), structure, reference)
            }
            let owner = preparePlace(base, stableIndices: stableIndices)
            let offset = module.layouts.fieldOffset(structure, index)
            return observedPlace(.member(owner, base: layout(of: base), offset: offset), firing) {
                .value(owner, layout: layout(of: base), offset: offset)
            }
        case .forceUnwrap(let value):
            return .unwrapped(preparePlace(value, stableIndices: stableIndices), base: layout(of: value))
        case .stateValue(let box):
            let reference = operand(box).ref
            return .tracked(.box(reference, isState: true), storage: reference, setsAfterUserCode: true)
        case .bindingValue(let binding):
            return .binding(operand(binding).ref)
        case .subscriptGet(let base, let index):
            let place = preparePlace(base, stableIndices: stableIndices)
            if !stableIndices {
                return .element(place, index: operand(index).raw)
            }
            let position = allocate(.rawSlot)
            emit(index, into: position)
            return .element(place, index: position.raw)
        default:
            return .registers(operand(expression))
        }
    }

    private func isBoxAccess(_ place: Place, storage: Int) -> Bool {
        switch place {
        case .box(let box, _), .boxField(let box, _, _, _): box == storage
        default: false
        }
    }

    private func loadOpcode(_ op: Opcode, box: Int) -> Opcode {
        guard storageNotedByItsFirstLoad == box else { return op }
        storageNotedByItsFirstLoad = nil
        return op == .boxLoadRaw ? .boxLoadRawNotingWrite : .boxTakeRefNotingWrite
    }

    private func trackedIfObserved(_ place: Place, _ structure: StructDecl, _ reference: Int) -> Place {
        structure.tracksWrites ? .tracked(place, storage: reference, setsAfterUserCode: false) : place
    }

    func loadBoxField(_ box: Int, offset: Layout, into target: Slots, layout: Layout, taking: Bool) {
        for index in 0..<layout.raw {
            emitOp(loadOpcode(.boxLoadRaw, box: box), target.raw + index, box, offset.raw + index)
        }
        for index in 0..<layout.ref {
            emitOp(taking ? loadOpcode(.boxTakeRef, box: box) : .boxLoadRef, target.ref + index, box, offset.ref + index)
        }
    }

    func storeBoxField(_ box: Int, offset: Layout, from source: Slots, layout: Layout) {
        for index in 0..<layout.raw {
            emitOp(.boxStoreRaw, box, source.raw + index, offset.raw + index)
        }
        for index in 0..<layout.ref {
            emitOp(.boxStoreRef, box, source.ref + index, offset.ref + index)
        }
    }

    @inline(never)
    func reportOverlappingAccess(to base: Expr, from body: [Stmt]) {
        guard let access = storagePath(of: base) else { return }
        let expressions = body.flatMap(\.expressions)
        guard expressions.contains(where: { touches(access, in: $0) }) else { return }
        module.report(
            .overlappingAccess,
            at: base.position,
            item: "'\(access.root.name)' is read while an optional chain modifies it",
            alternative: "copy the value into a let before the chain"
        )
    }

    private func touches(_ access: StoragePath, in expression: Expr) -> Bool {
        if case .closure(let function) = expression.kind, access.root.isCaptured {
            return function.captures.contains { $0 === access.root }
        }
        guard let found = storagePath(of: expression) else {
            return expression.children.contains { touches(access, in: $0) }
        }
        if found.root === access.root, access.overlaps(found) {
            return true
        }
        return found.indices.contains { touches(access, in: $0) }
    }

    private func storagePath(of expression: Expr) -> StoragePath? {
        switch expression.kind {
        case .variable(let variable):
            return StoragePath(root: variable, fields: [], indices: [])
        case .field(let base, let index):
            guard case .structure(let structure) = resolved(base.type), !structure.isClass, let path = storagePath(of: base) else { return nil }
            return path.extended(by: index)
        case .forceUnwrap(let base):
            return storagePath(of: base)?.sealed()
        case .subscriptGet(let base, let index):
            return storagePath(of: base)?.sealed(adding: index)
        default:
            return nil
        }
    }

    func withRead(_ place: Place, layout: Layout, _ body: (Slots) -> Void) {
        switch place {
        case .registers(let slots):
            body(slots)
        case .member(let base, let baseLayout, let offset):
            withRead(base, layout: baseLayout) { body($0.advanced(by: offset)) }
        case .unwrapped(let base, let baseLayout):
            withRead(base, layout: baseLayout) { optional in
                emitUnwrapCheck(optional)
                body(optional.advanced(by: .rawSlot))
            }
        case .box(let box, _):
            let temporary = allocate(layout)
            for offset in 0..<layout.raw {
                emitOp(.boxLoadRaw, temporary.raw + offset, box, offset)
            }
            for offset in 0..<layout.ref {
                emitOp(.boxLoadRef, temporary.ref + offset, box, offset)
            }
            body(temporary)
        case .boxField(let box, let offset, _, _):
            let temporary = allocate(layout)
            loadBoxField(box, offset: offset, into: temporary, layout: layout, taking: false)
            body(temporary)
        case .binding(let binding):
            let temporary = allocate(layout)
            emitBinding(.read, temporary.raw, temporary.ref, binding, layout.raw, layout.ref)
            body(temporary)
        case .global(let variable):
            let temporary = allocate(layout)
            emitVariableRead(variable, into: temporary, layout: layout)
            body(temporary)
        case .element(let base, let index):
            withRead(base, layout: .refSlot) { array in
                let element = allocate(layout)
                emitArrayRead(array: array.ref, index: index, into: element, layout: layout, taking: false)
                body(element)
            }
        case .observed(let plain, _), .tracked(let plain, _, _):
            withRead(plain, layout: layout, body)
        }
    }

    func withAccess(_ place: Place, layout: Layout, spansUserCode: Bool = false, _ body: (Slots) -> Void) {
        if spansUserCode { userCodeAccessDepth += 1 }
        defer { if spansUserCode { userCodeAccessDepth -= 1 } }
        switch place {
        case .registers(let slots):
            body(slots)
        case .member(let base, let baseLayout, let offset):
            withAccess(base, layout: baseLayout, spansUserCode: spansUserCode) { body($0.advanced(by: offset)) }
        case .unwrapped(let base, let baseLayout):
            withAccess(base, layout: baseLayout, spansUserCode: spansUserCode) { optional in
                emitUnwrapCheck(optional)
                body(optional.advanced(by: .rawSlot))
            }
        case .box(let box, let isState):
            let copiesForUserCode = spansUserCode && isState
            let temporary = allocate(layout)
            for offset in 0..<layout.raw {
                emitOp(loadOpcode(.boxLoadRaw, box: box), temporary.raw + offset, box, offset)
            }
            for offset in 0..<layout.ref {
                emitOp(copiesForUserCode ? .boxLoadRef : loadOpcode(.boxTakeRef, box: box), temporary.ref + offset, box, offset)
            }
            if spansUserCode && !copiesForUserCode {
                emitBoxAccess(.boxBeginAccess, box, .whole)
            }
            body(temporary)
            if spansUserCode && !copiesForUserCode {
                emitBoxAccess(.boxEndAccess, box, .whole)
            }
            storeBox(box, from: temporary, layout: layout)
        case .boxField(let box, let offset, let access, let isState):
            let copiesForUserCode = spansUserCode && isState
            let temporary = allocate(layout)
            loadBoxField(box, offset: offset, into: temporary, layout: layout, taking: !copiesForUserCode)
            if spansUserCode && !copiesForUserCode {
                emitBoxAccess(.boxBeginAccess, box, access)
            }
            body(temporary)
            if spansUserCode && !copiesForUserCode {
                emitBoxAccess(.boxEndAccess, box, access)
            }
            storeBoxField(box, offset: offset, from: temporary, layout: layout)
        case .binding(let binding):
            let temporary = allocate(layout)
            if !spansUserCode {
                emitOp(.noteWrite, binding)
            }
            emitBinding(spansUserCode ? .read : .take, temporary.raw, temporary.ref, binding, layout.raw, layout.ref)
            body(temporary)
            if spansUserCode {
                emitOp(.noteWrite, binding)
            }
            emitBinding(.store, temporary.raw, temporary.ref, binding, layout.raw, layout.ref)
        case .global(let variable):
            let temporary = allocate(layout)
            emitVariableRead(variable, into: temporary, layout: layout)
            let global = module.globalSlots(for: variable)
            for offset in 0..<layout.ref {
                emitWide(.globalTakeRef, temporary.ref + offset, global.ref + offset)
            }
            let accessIndex = module.globalAccessIndex(for: variable)
            if spansUserCode {
                emitWide(.globalBeginAccess, 0, accessIndex)
            }
            body(temporary)
            if spansUserCode {
                emitWide(.globalEndAccess, 0, accessIndex)
            }
            storeGlobal(variable, from: temporary, layout: layout)
        case .element(let base, let index):
            withAccess(base, layout: .refSlot, spansUserCode: spansUserCode) { array in
                let element = allocate(layout)
                emitArrayRead(array: array.ref, index: index, into: element, layout: layout, taking: true)
                body(element)
                emitArrayWrite(array: array.ref, index: index, from: element, layout: layout)
            }
        case .observed(let plain, let write):
            withObservedAccess(plain, write, layout: layout, spansUserCode: spansUserCode, body)
        case .tracked(let plain, let storage, let setsAfterUserCode) where spansUserCode && setsAfterUserCode:
            withAccess(plain, layout: layout, spansUserCode: true) { slots in
                body(slots)
                emitOp(.noteWrite, storage)
            }
        case .tracked(let plain, let storage, _) where !spansUserCode && layout.total > 0 && isBoxAccess(plain, storage: storage):
            storageNotedByItsFirstLoad = storage
            withAccess(plain, layout: layout, spansUserCode: false, body)
        case .tracked(let plain, let storage, _):
            emitOp(.noteWrite, storage, spansUserCode ? 1 : 0)
            withAccess(plain, layout: layout, spansUserCode: spansUserCode, body)
        }
    }

    private func emitBoxAccess(_ op: Opcode, _ box: Int, _ access: SlotAccess) {
        emitWide(op, box, Int(Int32(bitPattern: access.raw)))
        emitWide(.extended, 0, Int(Int32(bitPattern: access.ref)))
    }

    func emitAssignment(_ target: Expr, _ value: Expr) {
        let size = layout(of: target)
        let place = preparePlace(target, stableIndices: true)
        if case .registers(let slots) = place, size.total <= 1, writesDestinationLast(value) {
            emit(value, into: slots)
            return
        }
        let source = allocate(size)
        emit(value, into: source)
        currentPosition = target.position
        if case .element(let base, let index) = place {
            withAccess(base, layout: .refSlot) { array in
                emitArrayWrite(array: array.ref, index: index, from: source, layout: size)
            }
            return
        }
        withAccess(place, layout: size) { slots in
            moveSlots(from: source, to: slots, layout: size, consuming: true)
        }
    }

    func emitCompoundAssignment(_ name: ArithmeticOperator, _ target: Expr, _ value: Expr) {
        let size = layout(of: target)
        let type = resolved(target.type)
        let place = preparePlace(target, stableIndices: true)
        if type == .int, let immediate = smallImmediate(name, value) {
            currentPosition = target.position
            withAccess(place, layout: size) { slots in
                append(Instruction(.addIntImmediate, a: register(slots.raw), b: register(slots.raw), c: UInt16(bitPattern: immediate)))
            }
            return
        }
        let source = allocate(size)
        emit(value, into: source)
        currentPosition = target.position
        withAccess(place, layout: size) { slots in
            if isTextual(type) {
                let joined = allocate(Layout(raw: 0, ref: 2))
                emitOp(.takeRef, joined.ref, slots.ref)
                emitOp(.takeRef, joined.ref + 1, source.ref)
                emitOp(.concat, slots.ref, joined.ref, 2)
            } else if case .array = type {
                emitLibraryInstruction(.arrayAppendContents, slots, source, place: slots.ref)
            } else if type == .int || type == .double {
                emitOp(arithmeticOpcode(name, isDouble: type == .double), slots.raw, slots.raw, source.raw)
            } else {
                reportUnexpectedType("compound assignment", type)
            }
        }
    }

    func emitMutatingCall(_ function: FunctionDecl, _ target: Expr, _ arguments: [Expr], into result: Slots) {
        let isChecked = checkedCallee == ObjectIdentifier(function) && checkedFailure != nil
        refuseUncheckedThrowingCall(function)
        requireSharedRepresentations([target] + arguments, (function.selfVariable.map { [$0.type] } ?? []) + function.parameters.map(\.variable.type))
        let selfLayout = layout(of: target)
        let place = preparePlace(target, stableIndices: true)
        let values = arguments.map { argument -> (slots: Slots, layout: Layout) in
            let size = layout(of: argument)
            return (allocate(size), size)
        }
        for index in evaluationOrder(of: arguments) {
            withTemporaries { emit(arguments[index], into: values[index].slots) }
        }
        let resultLayout = module.layouts.layout(of: function.result)
        let position = currentPosition
        let pendingError = isChecked && runsObservers(place) ? holdPendingError() : nil
        let outerFlag = abandonedChangeFlag
        abandonedChangeFlag = pendingError?.flag
        defer { abandonedChangeFlag = outerFlag }
        withAccess(place, layout: selfLayout, spansUserCode: true) { slots in
            let window = allocate(selfLayout)
            moveSlots(from: slots, to: window, layout: selfLayout, consuming: true)
            for value in values {
                moveSlots(from: value.slots, to: allocate(value.layout), layout: value.layout, consuming: true)
            }
            currentPosition = position
            emitOp(.call, module.index(of: function), window.raw, window.ref)
            rawTop = window.raw
            refTop = window.ref
            let selfBack = allocate(selfLayout)
            let returned = allocate(resultLayout)
            moveSlots(from: selfBack, to: slots, layout: selfLayout, consuming: true)
            moveSlots(from: returned, to: result, layout: resultLayout, consuming: true)
            rawTop = window.raw
            refTop = window.ref
            if let pendingError { setAside(pendingError) }
        }
        if let pendingError { restore(pendingError) }
    }

    func emitBuiltin(_ builtin: Builtin, _ arguments: [Expr], type: TypeRef, into target: Slots) {
        switch builtin {
        case .print:
            emitPrint(arguments)
        case .numericConversion:
            emitNumericConversion(arguments[0], to: resolved(type), into: target)
        case .stringConversion:
            emitStringForm(of: arguments[0], into: target.ref)
        case .absolute:
            let source = operand(arguments[0])
            emitOp(resolved(type) == .double ? .absDouble : .absInt, target.raw, source.raw)
        case .minimum, .maximum:
            emitMinMax(builtin, arguments, type: type, into: target)
        case .arrayCount:
            emitOp(.arrayCount, target.raw, operand(arguments[0]).ref)
        case .arrayIsEmpty:
            let count = allocate(.rawSlot).raw
            let zero = allocate(.rawSlot).raw
            emitOp(.arrayCount, count, operand(arguments[0]).ref)
            emitWide(.loadInt, zero, 0)
            emitOp(.eqInt, target.raw, count, zero)
        case .arrayAppend:
            emitAppend(arguments[0], arguments[1])
        case .arrayRemoveLast:
            let place = preparePlace(arguments[0], stableIndices: true)
            withAccess(place, layout: .refSlot) { array in
                emitOp(.arrayRemoveLast, array.ref, target.raw, target.ref)
            }
        case .arrayInsert:
            emitInsert(arguments[0], arguments[1], at: arguments[2])
        case .arrayRemoveAt:
            emitRemove(arguments[0], at: arguments[1], type: type, into: target)
        case .arrayRemoveAll:
            emitRemoveAll(arguments[0])
        case .boolToggle:
            let place = preparePlace(arguments[0], stableIndices: true)
            withAccess(place, layout: .rawSlot) { flag in
                emitOp(.notBool, flag.raw, flag.raw)
            }
        case .arrayFirst, .arrayLast:
            emitEndElement(arguments[0], isFirst: builtinIsFirst(builtin), type: type, into: target)
        case .arrayContains:
            emitContains(arguments[0], arguments[1], into: target.raw)
        case .stringCount:
            emitOp(.stringCount, target.raw, operand(arguments[0]).ref)
        case .stringIsEmpty:
            emitOp(.stringIsEmpty, target.raw, operand(arguments[0]).ref)
        case .stringUppercased:
            emitOp(.stringUppercased, target.ref, operand(arguments[0]).ref)
        case .stringLowercased:
            emitOp(.stringLowercased, target.ref, operand(arguments[0]).ref)
        case .stringHasPrefix, .stringHasSuffix:
            let text = stableOperand(arguments[0], before: [arguments[1]])
            let affix = operand(arguments[1])
            emitOp(builtinIsPrefix(builtin) ? .stringHasPrefix : .stringHasSuffix, target.raw, text.ref, affix.ref)
        case .uuidRandom:
            emitUUID(.random, target.raw, 0)
        case .uuidString:
            emitUUID(.string, target.ref, operand(arguments[0]).raw)
        case .uuidParse:
            emitUUID(.parse, target.raw, operand(arguments[0]).ref)
        case .library(let function):
            emitLibrary(function, arguments, into: target)
        case .trapIfContainersNestTooDeeply:
            emitTrap(.containersNestedTooDeeply, when: operand(arguments[0]).raw)
        case .trapIfNavigationWouldReorder:
            emitTrap(.navigationWouldReorder, when: operand(arguments[0]).raw)
        case .trapIfNavigationTooDeep:
            emitTrap(.navigationTooDeep, when: operand(arguments[0]).raw)
        case .trapIfNavigationDidNotSettle:
            emitTrap(.navigationDidNotSettle, when: operand(arguments[0]).raw)
        case .taskSleep:
            emitSuspension(nanoseconds: operand(arguments[0]).raw, into: target.raw)
        }
    }

    @inline(never)
    private func emitTrap(_ reason: TrapReason, when condition: Int) {
        let isFine = emitJump(.jumpIfFalse, condition)
        emitOp(.trap, Int(reason.rawValue))
        patch(isFine)
    }

    private func emitLibrary(_ function: LibraryFunction, _ arguments: [Expr], into target: Slots) {
        guard let operation = LibraryOperation(rawValue: function.rawValue), String(describing: operation) == String(describing: function) else {
            module.report(.unsupportedMember, at: currentPosition, item: "library function \(function) has no matching operation")
            return
        }
        if function == .networkFinish || function == .urlErrorDescription, urlErrorCodes.map(\.name) != urlErrorCodeNames {
            module.report(.unsupportedMember, at: currentPosition, item: "URLError codes in EngineIR and EngineBytecode differ")
            return
        }
        if function == .arrayRepeating {
            emitRepeatingArray(arguments, into: target)
            return
        }
        if function == .makeObject, let value = arguments.first {
            emitMakeObject(value, into: target)
            return
        }
        guard function.mutatesFirstArgument, let array = arguments.first else {
            let window = emitLibraryArguments(arguments)
            emitLibraryInstruction(operation, target, window, place: 0)
            return
        }
        let place = preparePlace(array, stableIndices: true)
        let window = emitLibraryArguments(Array(arguments.dropFirst()))
        withAccess(place, layout: .refSlot) { slot in
            emitLibraryInstruction(operation, target, window, place: slot.ref)
        }
    }

    private func emitRepeatingArray(_ arguments: [Expr], into target: Slots) {
        let element = layout(of: arguments[0])
        let header = allocate(Layout(raw: 3, ref: 0))
        let value = allocate(element)
        withTemporaries { emit(arguments[0], into: value) }
        withTemporaries { emit(arguments[1], into: Slots(raw: header.raw, ref: refTop)) }
        emitWide(.loadInt, header.raw + 1, element.raw)
        emitWide(.loadInt, header.raw + 2, element.ref)
        emitLibraryInstruction(.arrayRepeating, target, Slots(raw: header.raw, ref: value.ref), place: 0)
    }

    private func emitMakeObject(_ value: Expr, into target: Slots) {
        let size = layout(of: value)
        let window = allocate(Layout(raw: 2 + size.raw, ref: size.ref))
        withTemporaries { emit(value, into: window.advanced(by: Layout(raw: 2, ref: 0))) }
        emitObject(from: window, layout: size, into: target)
    }

    func emitObject(from window: Slots, layout size: Layout, into target: Slots) {
        emitWide(.loadInt, window.raw, size.raw)
        emitWide(.loadInt, window.raw + 1, size.ref)
        emitLibraryInstruction(.makeObject, target, window, place: 0)
    }

    private func emitLibraryArguments(_ arguments: [Expr]) -> Slots {
        let total = arguments.reduce(Layout.empty) { $0 + layout(of: $1) }
        let window = allocate(total)
        var offset = Layout.empty
        for argument in arguments {
            withTemporaries { emit(argument, into: window.advanced(by: offset)) }
            offset = offset + layout(of: argument)
        }
        return window
    }

    func emitLibraryInstruction(_ operation: LibraryOperation, _ target: Slots, _ window: Slots, place: Int) {
        emitOp(.library, target.raw, target.ref, window.raw)
        append(Instruction(.extended, a: operation.rawValue, b: register(window.ref), c: register(place)))
    }

    private func emitUUID(_ operation: UUIDOperation, _ a: Int, _ b: Int) {
        emitOp(.uuid, a, b)
        append(Instruction(.extended, a: operation.rawValue))
    }

    private func builtinIsFirst(_ builtin: Builtin) -> Bool {
        if case .arrayFirst = builtin { return true }
        return false
    }

    private func builtinIsPrefix(_ builtin: Builtin) -> Bool {
        if case .stringHasPrefix = builtin { return true }
        return false
    }

    private func emitPrint(_ arguments: [Expr]) {
        let partCount = max(arguments.count * 2 - 1, 0)
        let base = allocate(Layout(raw: 0, ref: partCount)).ref
        for (index, argument) in arguments.enumerated() {
            if index > 0 {
                emitWide(.loadString, base + index * 2 - 1, module.string(" "))
            }
            emitStringForm(of: argument, into: base + index * 2)
        }
        let line = allocate(.refSlot)
        emitOp(.concat, line.ref, base, partCount)
        emitOp(.emit, line.ref)
    }

    private func emitNumericConversion(_ value: Expr, to target: TypeRef, into slots: Slots) {
        let source = resolved(value.type)
        let input = operand(value)
        switch (source, target) {
        case (.int, .double): emitOp(.intToDouble, slots.raw, input.raw)
        case (.double, .int): emitOp(.doubleToInt, slots.raw, input.raw)
        default: emitOp(.moveRaw, slots.raw, input.raw)
        }
    }

    private func emitMinMax(_ builtin: Builtin, _ arguments: [Expr], type: TypeRef, into target: Slots) {
        let first = stableOperand(arguments[0], before: [arguments[1]])
        let second = operand(arguments[1])
        let isMinimum: Bool
        if case .minimum = builtin { isMinimum = true } else { isMinimum = false }
        let opcode: Opcode
        if resolved(type) == .double || resolved(type) == .date {
            opcode = isMinimum ? .minDouble : .maxDouble
        } else {
            opcode = isMinimum ? .minInt : .maxInt
        }
        emitOp(opcode, target.raw, first.raw, second.raw)
    }

    private func emitAppend(_ array: Expr, _ value: Expr) {
        let size = layout(of: value)
        let place = preparePlace(array, stableIndices: true)
        let slots = allocate(size)
        emit(value, into: slots)
        withAccess(place, layout: .refSlot) { target in
            emitOp(.arrayAppend, target.ref, slots.raw, slots.ref)
        }
    }

    private func emitInsert(_ array: Expr, _ value: Expr, at index: Expr) {
        let size = layout(of: value)
        let place = preparePlace(array, stableIndices: true)
        let slots = allocate(Layout(raw: 1 + size.raw, ref: size.ref))
        emit(value, into: slots.advanced(by: .rawSlot))
        emit(index, into: slots)
        withAccess(place, layout: .refSlot) { target in
            emitOp(.arrayInsert, target.ref, slots.raw, slots.ref)
        }
    }

    private func emitRemove(_ array: Expr, at index: Expr, type: TypeRef, into target: Slots) {
        let element = module.layouts.layout(of: type)
        let place = preparePlace(array, stableIndices: true)
        let slots = allocate(Layout(raw: max(1, element.raw), ref: element.ref))
        emit(index, into: slots)
        withAccess(place, layout: .refSlot) { array in
            emitOp(.arrayRemoveAt, array.ref, slots.raw, slots.ref)
        }
        moveSlots(from: slots, to: target, layout: element, consuming: true)
    }

    private func emitRemoveAll(_ array: Expr) {
        guard case .array(let element) = resolved(array.type) else { return }
        let stride = module.layouts.layout(of: element)
        let place = preparePlace(array, stableIndices: true)
        withAccess(place, layout: .refSlot) { target in
            emitOp(.newArray, target.ref, stride.raw, stride.ref)
        }
    }

    private func emitEndElement(_ array: Expr, isFirst: Bool, type: TypeRef, into target: Slots) {
        guard case .optional(let element) = resolved(type) else { return }
        let source = operand(array)
        let count = allocate(.rawSlot).raw
        let index = allocate(.rawSlot).raw
        emitOp(.arrayCount, count, source.ref)
        emitWide(.loadInt, index, 0)
        emitOp(.ltInt, target.raw, index, count)
        let isEmpty = emitJump(.jumpIfFalse, target.raw)
        if !isFirst {
            append(Instruction(.addIntImmediate, a: register(index), b: register(count), c: UInt16(bitPattern: -1)))
        }
        emitArrayRead(
            array: source.ref,
            index: index,
            into: target.advanced(by: .rawSlot),
            layout: module.layouts.layout(of: element),
            taking: false
        )
        patch(isEmpty)
    }

    private func emitContains(_ array: Expr, _ value: Expr, into target: Int) {
        let source = stableOperand(array, before: [value])
        let needle = operand(value)
        switch resolved(value.type) {
        case .string, .substring, .character: emitOp(.arrayContainsString, target, source.ref, needle.ref)
        case .double, .date: emitOp(.arrayContainsDouble, target, source.ref, needle.raw)
        case .int, .bool: emitOp(.arrayContainsRaw, target, source.ref, needle.raw)
        case .enumeration(let declaration) where !declaration.hasPayloads: emitOp(.arrayContainsRaw, target, source.ref, needle.raw)
        default: emitContainsLoop(array: source.ref, needle: needle, type: value.type, into: target)
        }
    }

    private func emitContainsLoop(array: Int, needle: Slots, type: TypeRef, into target: Int) {
        let size = module.layouts.layout(of: type)
        let index = allocate(.rawSlot).raw
        let count = allocate(.rawSlot).raw
        let matched = allocate(.rawSlot).raw
        let element = allocate(size)
        emitWide(.loadInt, index, 0)
        emitWide(.loadInt, target, 0)
        emitOp(.arrayCount, count, array)
        let start = code.count
        emitOp(.ltInt, matched, index, count)
        let exhausted = emitJump(.jumpIfFalse, matched)
        emitArrayRead(array: array, index: index, into: element, layout: size, taking: false)
        emitEquality(type: type, left: element, right: needle, into: matched)
        let found = emitJump(.jumpIfTrue, matched)
        append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
        emitJumpBack(.jump, to: start)
        patch(found)
        emitWide(.loadInt, target, 1)
        patch(exhausted)
    }
}

extension FunctionEmitter {
    func emitBinding(_ operation: BindingOperation, _ a: Int, _ b: Int, _ c: Int, _ first: Int = 0, _ second: Int = 0) {
        emitOp(.binding, a, b, c)
        append(Instruction(.extended, a: operation.rawValue, b: register(first), c: register(second)))
    }

    func emitProjection(_ base: Expr, _ steps: [ProjectionStep], into target: Int) {
        let source = operand(base).ref
        let path = projectionPath(from: base.type, steps, at: base.position)
        let start = allocate(Layout(raw: path.count, ref: 0)).raw
        for (offset, part) in path.enumerated() {
            switch part {
            case .offset(let value):
                emitWide(.loadInt, start + offset, value)
            case .index(let index):
                withTemporaries { emit(index, into: Slots(raw: start + offset, ref: refTop)) }
            }
        }
        emitBinding(.project, target, source, start, path.count)
    }

    private func projectionPath(from type: TypeRef, _ steps: [ProjectionStep], at position: Int32) -> [ProjectionPathPart] {
        let emptyPath: [ProjectionPathPart] = [.offset(0), .offset(0)]
        guard case .stateBox(var current) = resolved(type) else { return emptyPath }
        var offset = Layout.empty
        var path: [ProjectionPathPart] = []
        for step in steps {
            switch (step, resolved(current)) {
            case (.field(let index), .structure(let structure)) where index < structure.fields.count:
                offset = offset + module.layouts.fieldOffset(structure, index)
                current = structure.fields[index].type
            case (.index(let index), .array(let element)):
                path.append(.offset(offset.ref))
                path.append(.index(index))
                offset = .empty
                current = element
            default:
                module.report(.unsupportedSyntax, at: position, item: "binding path that does not fit its value")
                return emptyPath
            }
        }
        path.append(.offset(offset.raw))
        path.append(.offset(offset.ref))
        return path
    }
}

enum ProjectionPathPart {
    case offset(Int)
    case index(Expr)
}
