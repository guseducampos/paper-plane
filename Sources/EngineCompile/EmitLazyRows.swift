import EngineBytecode
import EngineIR

extension FunctionEmitter {
    func emitLazyForEachViews(_ rows: LazyRows, into target: Int) {
        let rawMark = rawTop
        let refMark = refTop
        emitWide(.viewEnter, 0, rows.site)
        let isText = isTextual(resolved(rows.id.type))
        let window = allocate(Layout(raw: 6, ref: 4))
        let lower = window.raw
        let count = window.raw + 1
        let site = window.raw + 3
        let keys = window.ref
        let builder = window.ref + 1
        let collected = window.ref + 3
        let held = allocate(module.layouts.layout(of: rows.held.type))
        bind(rows.held, to: held)
        emitOp(.clearRefRange, window.ref, 4)
        switch rows.source {
        case .range(let lowerBound, let upperBound, let inclusive):
            emitLazyRange(lowerBound, upperBound, inclusive: inclusive, lower: lower, count: count)
            emitOp(.moveRaw, held.raw, lower)
        case .array(let array):
            emit(array, into: held)
            emitWide(.loadInt, lower, 0)
            emitOp(.arrayCount, count, held.ref)
            emitLazyKeys(rows, isText: isText, held: held.ref, count: count, into: keys)
        }
        emitWide(.loadInt, window.raw + 2, rows.idKind)
        emitWide(.loadInt, window.raw + 4, rows.isListRow ? 1 : 0)
        emitWide(.loadInt, window.raw + 5, rowCaptureComparison(of: rows))
        emitClosure(rows.builder, into: builder)
        emitLibraryInstruction(.lazyRowSite, Slots(raw: site, ref: window.ref + 2), Slots(raw: rawTop, ref: refTop), place: 0)
        let leases = allocate(.refSlot).ref
        withTemporaries {
            let arguments = allocate(Layout(raw: 5, ref: 1))
            emitOp(.moveRaw, arguments.raw, site)
            emitOp(.moveRaw, arguments.raw + 1, lower)
            emitOp(.moveRaw, arguments.raw + 2, count)
            emitWide(.loadInt, arguments.raw + 3, isText ? 1 : 0)
            emitOp(.moveRaw, arguments.raw + 4, window.raw + 4)
            emitOp(.moveRef, arguments.ref, keys)
            emitLibraryInstruction(.lazyRowLeases, Slots(raw: rawTop, ref: leases), arguments, place: 0)
        }
        emitOp(.newArray, collected, 0, 1)
        emitLeasedRows(leases: leases, builder: builder, into: collected)
        emitOp(.makeView, target, window.raw, window.ref)
        emitOp(.extended, module.viewLayout(api: lazyRowsViewAPI, arguments: [.int, .int, .int, .int, .numbers, .action, .view, .views, .int, .int]))
        emitOp(.viewExit)
        release(rawMark: rawMark, refMark: refMark)
    }

    private func emitLazyRange(_ lowerBound: Expr, _ upperBound: Expr, inclusive: Bool, lower: Int, count: Int) {
        withTemporaries {
            let upper = allocate(.rawSlot).raw
            let flag = allocate(.rawSlot).raw
            emit(lowerBound, into: Slots(raw: lower, ref: refTop))
            emit(upperBound, into: Slots(raw: upper, ref: refTop))
            emitOp(.leInt, flag, lower, upper)
            let isValid = emitJump(.jumpIfTrue, flag)
            emitOp(.trap, Int(TrapReason.invalidRange.rawValue))
            patch(isValid)
            emitOp(.subInt, count, upper, lower)
            if inclusive {
                append(Instruction(.addIntImmediate, a: register(count), b: register(count), c: 1))
            }
        }
    }

    private func emitLazyKeys(_ rows: LazyRows, isText: Bool, held: Int, count: Int, into keys: Int) {
        withTemporaries {
            emitOp(.newArray, keys, isText ? 0 : 1, isText ? 1 : 0)
            let index = allocate(.rawSlot).raw
            let flag = allocate(.rawSlot).raw
            let elementLayout = module.layouts.layout(of: rows.element.type)
            let element = allocate(elementLayout)
            bind(rows.element, to: element)
            let key = allocate(isText ? .refSlot : .rawSlot)
            emitWide(.loadInt, index, 0)
            let start = code.count
            emitOp(.ltInt, flag, index, count)
            let exit = emitJump(.jumpIfFalse, flag)
            emitArrayRead(array: held, index: index, into: element, layout: elementLayout, taking: false)
            withTemporaries { emit(rows.id, into: key) }
            emitOp(.arrayAppend, keys, key.raw, key.ref)
            append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
            emitJumpBack(.jump, to: start)
            patch(exit)
        }
    }

    private func emitLeasedRows(leases: Int, builder: Int, into collected: Int) {
        withTemporaries {
            let position = allocate(.rawSlot).raw
            let total = allocate(.rawSlot).raw
            let flag = allocate(.rawSlot).raw
            let index = allocate(.rawSlot).raw
            let generation = allocate(.rawSlot).raw
            emitLazyRowsMarker(-3)
            emitWide(.loadInt, position, 0)
            emitOp(.arrayCount, total, leases)
            let start = code.count
            emitOp(.ltInt, flag, position, total)
            let exit = emitJump(.jumpIfFalse, flag)
            emitOp(.arrayGetRaw, index, leases, position)
            append(Instruction(.addIntImmediate, a: register(position), b: register(position), c: 1))
            emitOp(.arrayGetRaw, generation, leases, position)
            append(Instruction(.addIntImmediate, a: register(position), b: register(position), c: 1))
            withTemporaries {
                let ignored = allocate(.rawSlot)
                emitLibraryInstruction(.lazyRowGeneration, ignored, Slots(raw: generation, ref: refTop), place: 0)
                let arguments = allocate(.rawSlot)
                emitOp(.moveRaw, arguments.raw, index)
                emitOp(.callClosure, builder, arguments.raw, arguments.ref)
                rawTop = arguments.raw
                refTop = arguments.ref
                let row = allocate(.refSlot)
                emitOp(.arrayAppend, collected, row.raw, row.ref)
            }
            emitJumpBack(.jump, to: start)
            patch(exit)
            emitLazyRowsMarker(-2)
        }
    }

    private func emitLazyRowsMarker(_ marker: Int) {
        withTemporaries {
            let ignored = allocate(.rawSlot)
            let argument = allocate(.rawSlot)
            emitWide(.loadInt, argument.raw, marker)
            emitLibraryInstruction(.lazyRowGeneration, ignored, Slots(raw: argument.raw, ref: refTop), place: 0)
        }
    }

    func emitLazyRow(_ rows: LazyRows, into target: Int) {
        let rawMark = rawTop
        let refMark = refTop
        let isText = isTextual(resolved(rows.id.type))
        let elementLayout = module.layouts.layout(of: rows.element.type)
        let element = allocate(elementLayout)
        bind(rows.element, to: element)
        let index = allocate(.rawSlot)
        emitVariableRead(rows.index, into: index, layout: .rawSlot)
        let held = allocate(module.layouts.layout(of: rows.held.type))
        emitVariableRead(rows.held, into: held, layout: module.layouts.layout(of: rows.held.type))
        switch rows.source {
        case .range:
            emitOp(.addInt, element.raw, held.raw, index.raw)
        case .array:
            emitArrayRead(array: held.ref, index: index.raw, into: element, layout: elementLayout, taking: false)
        }
        let generation = allocate(.rawSlot).raw
        withTemporaries {
            let query = allocate(.rawSlot)
            emitWide(.loadInt, query.raw, -1)
            emitLibraryInstruction(.lazyRowGeneration, Slots(raw: generation, ref: refTop), query, place: 0)
        }
        let rowKinds: [ViewArgumentKind?] = [isText ? .string : .int, .views, .int, .int, .int]
        let rowLayout = module.viewLayout(api: forEachElementAPI, arguments: rowKinds)
        let row = emitRow(id: rows.id, idKind: rows.idKind, body: rows.body, isText: isText, layout: rowLayout, extraRaw: [index.raw, generation])
        emitOp(.takeRef, target, row.ref)
        release(rawMark: rawMark, refMark: refMark)
    }
}
