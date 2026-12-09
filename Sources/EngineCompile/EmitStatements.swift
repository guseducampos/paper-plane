import EngineBytecode
import EngineIR

extension FunctionEmitter {
    func emit(_ statement: Stmt) {
        switch statement {
        case .expression(let value):
            currentPosition = value.position
            withTemporaries {
                _ = operand(value)
            }
        case .declare(let variable, let value):
            currentPosition = value.position
            emitDeclaration(variable, value)
        case .assign(let target, let value, let position), .delegateInitialization(let target, let value, let position):
            currentPosition = position
            withTemporaries { emitAssignment(target, value) }
        case .compoundAssign(let name, let target, let value, let position):
            currentPosition = position
            withTemporaries { emitCompoundAssignment(name, target, value) }
        case .ifElse(let conditions, let then, let otherwise):
            emitIf(conditions, then: then, otherwise: otherwise)
        case .guardElse(let conditions, let otherwise):
            emitGuard(conditions, otherwise: otherwise)
        case .whileLoop(let conditions, let body, let target):
            emitWhile(conditions, body: body, target: target)
        case .repeatWhile(let body, let condition, let target):
            emitRepeat(body: body, condition: condition, target: target)
        case .forRange(let variable, let lower, let upper, let inclusive, let body, let target, let position):
            currentPosition = position
            emitForRange(variable, lower, upper, inclusive: inclusive, body: body, target: target)
        case .forArray(let variable, let array, let body, let target):
            emitForArray(variable, array, body: body, target: target)
        case .switchOver(let subject, let cases, let target):
            emitSwitch(subject, cases, target: target)
        case .breakTo(let target):
            emitExit(target: target, isBreak: true)
        case .continueTo(let target):
            emitExit(target: target, isBreak: false)
        case .returnValue(let value, let position):
            currentPosition = position
            emitReturn(value)
        case .block(let statements):
            emitBlock(statements)
        case .localFunction(let variable, let declaration):
            emitLocalFunction(variable, declaration)
        case .optionalChained(let base, let binding, let body):
            emitOptionalChained(base, binding, body)
        case .throwError(let store):
            emit(store)
            emitErrorExit()
        case .doCatch(let body, let dispatch):
            emitDoCatch(body, dispatch)
        }
    }

    private func rangeComparison(for type: TypeRef) -> (ComparisonOperator, Slots, Slots, Int) -> Void {
        switch module.resolved.resolved(type) {
        case .string, .character, .substring:
            return { name, left, right, target in self.emitStringComparison(name, left.ref, right.ref, into: target) }
        case .double:
            return { name, left, right, target in
                self.emitOp(name == .less ? .ltDouble : .leDouble, target, left.raw, right.raw)
            }
        case .int:
            return { name, left, right, target in
                self.emitOp(name == .less ? .ltInt : .leInt, target, left.raw, right.raw)
            }
        default:
            reportUnexpectedType("range pattern", module.resolved.resolved(type))
            return { _, _, _, _ in }
        }
    }

    private func emitOptionalChained(_ base: Expr, _ binding: Variable, _ body: [Stmt]) {
        withTemporaries {
            let place = preparePlace(base, stableIndices: true)
            reportOverlappingAccess(to: base, from: body)
            withAccess(place, layout: layout(of: base), spansUserCode: true) { optional in
                let isNil = emitJump(.jumpIfFalse, optional.raw)
                bind(binding, to: optional.advanced(by: .rawSlot))
                emitBlock(body)
                patch(isNil)
            }
        }
    }

    private func emitDeclaration(_ variable: Variable, _ value: Expr) {
        let layout = module.layouts.layout(of: variable.type)
        if variable.isGlobal {
            withTemporaries {
                let temporary = allocate(layout)
                emit(value, into: temporary)
                storeGlobal(variable, from: temporary, layout: layout)
                if module.layouts.canHoldNilReference(variable.type) {
                    emitWide(.globalMarkInitialized, 0, module.globalAccessIndex(for: variable))
                }
            }
        } else if variable.isBoxed {
            let box = allocate(.refSlot).ref
            locals[ObjectIdentifier(variable)] = .boxed(box)
            withTemporaries {
                let temporary = allocate(layout)
                emit(value, into: temporary)
                emitOp(.newBox, box, layout.raw, layout.ref)
                storeBox(box, from: temporary, layout: layout)
            }
        } else if case .call(let function, let arguments) = value.kind,
                  !function.isMutating, !function.isThrowing,
                  module.layouts.layout(of: function.result) == layout {
            module.countEmittedExpression()
            if !module.shouldAbandonEmission {
                currentPosition = value.position
                let slots = emitCall(function, arguments)
                bind(variable, to: slots)
            } else {
                bind(variable, to: allocate(layout))
            }
        } else {
            let slots = allocate(layout)
            bind(variable, to: slots)
            withTemporaries { emit(value, into: slots) }
        }
    }

    func storeBox(_ box: Int, from source: Slots, layout: Layout) {
        for offset in 0..<layout.raw {
            emitOp(.boxStoreRaw, box, source.raw + offset, offset)
        }
        for offset in 0..<layout.ref {
            emitOp(.boxStoreRef, box, source.ref + offset, offset)
        }
    }

    func storeGlobal(_ variable: Variable, from source: Slots, layout: Layout) {
        emitWide(.globalCheckAccess, 0, module.globalAccessIndex(for: variable))
        let global = module.globalSlots(for: variable)
        for offset in 0..<layout.raw {
            emitWide(.globalStoreRaw, source.raw + offset, global.raw + offset)
        }
        for offset in 0..<layout.ref {
            emitWide(.globalStoreRef, source.ref + offset, global.ref + offset)
        }
    }

    private func emitLocalFunction(_ variable: Variable, _ declaration: FunctionDecl) {
        let slots = allocate(.refSlot)
        bind(variable, to: slots)
        emitClosure(declaration, into: slots.ref)
    }

    func emitCondition(_ conditions: [Condition], failures: inout [Int]) {
        for condition in conditions {
            switch condition {
            case .boolean(let value):
                currentPosition = value.position
                failures.append(emitFailureJump(value))
            case .optionalBinding(let variable, let value):
                currentPosition = value.position
                let layout = module.layouts.layout(of: variable.type)
                let bound = allocateVariable(variable, layout: layout)
                let rawMark = rawTop
                let refMark = refTop
                let source = operand(value)
                let failure = emitJump(.jumpIfFalse, source.raw)
                let payload = source.advanced(by: .rawSlot)
                writeVariable(variable, bound, from: payload, layout: layout)
                let passed = emitJump(.jump)
                patch(failure)
                let clearCount = refTop - refMark
                if clearCount > 0 {
                    emitOp(.clearRefRange, refMark, clearCount)
                }
                failures.append(emitJump(.jump))
                patch(passed)
                release(rawMark: rawMark, refMark: refMark)
            case .pattern(let pattern, let subject):
                emitPatternCondition(pattern, subject, failures: &failures)
            }
        }
    }

    private func emitFailureJump(_ value: Expr) -> Int {
        if let (left, right, isGreater) = integerOrdering(value) {
            let (lhs, rhs): (Int, Int) = withTemporaries {
                let lhs = stableOperand(left, before: [right]).raw
                return (lhs, operand(right).raw)
            }
            return isGreater ? emitJumpIfNotLess(rhs, lhs) : emitJumpIfNotLess(lhs, rhs)
        }
        if case .logicalNot(let negated) = value.kind {
            let flag: Int = withTemporaries { operand(negated).raw }
            return emitJump(.jumpIfTrue, flag)
        }
        let flag: Int = withTemporaries { operand(value).raw }
        return emitJump(.jumpIfFalse, flag)
    }

    private func emitPatternCondition(_ pattern: Pattern, _ subject: Expr, failures: inout [Int]) {
        currentPosition = subject.position
        for variable in pattern.boundVariables {
            _ = allocateVariable(variable, layout: module.layouts.layout(of: variable.type))
        }
        let rawMark = rawTop
        let refMark = refTop
        let value = allocate(module.layouts.layout(of: subject.type))
        emit(subject, into: value)
        var mismatches: [Int] = []
        emitPattern(pattern, value: value, type: subject.type, failures: &mismatches)
        let passed = emitJump(.jump)
        mismatches.forEach(patch)
        let clearCount = refTop - refMark
        if clearCount > 0 {
            emitOp(.clearRefRange, refMark, clearCount)
        }
        failures.append(emitJump(.jump))
        patch(passed)
        release(rawMark: rawMark, refMark: refMark)
    }

    private func allocateVariable(_ variable: Variable, layout: Layout) -> Slots {
        if variable.isBoxed {
            let box = allocate(.refSlot)
            locals[ObjectIdentifier(variable)] = .boxed(box.ref)
            return box
        }
        let slots = allocate(layout)
        bind(variable, to: slots)
        return slots
    }

    func writeVariable(_ variable: Variable, _ slots: Slots, from source: Slots, layout: Layout) {
        if variable.isBoxed {
            emitOp(.newBox, slots.ref, layout.raw, layout.ref)
            storeBox(slots.ref, from: source, layout: layout)
        } else {
            moveSlots(from: source, to: slots, layout: layout, consuming: false)
        }
    }

    private func emitIf(_ conditions: [Condition], then: [Stmt], otherwise: [Stmt]) {
        let rawMark = rawTop
        let refMark = refTop
        var failures: [Int] = []
        emitCondition(conditions, failures: &failures)
        emitBlock(then)
        let bindingRefTop = refTop
        let bindingRefs = bindingRefTop - refMark
        if bindingRefs > 0 {
            emitOp(.clearRefRange, refMark, bindingRefs)
        }
        if otherwise.isEmpty {
            failures.forEach(patch)
        } else {
            let end = emitJump(.jump)
            failures.forEach(patch)
            if bindingRefs > 0 {
                emitOp(.clearRefRange, refMark, bindingRefs)
            }
            rawTop = rawMark
            refTop = refMark
            emitBlock(otherwise)
            patch(end)
        }
        rawTop = rawMark
        refTop = refMark
    }

    private func emitGuard(_ conditions: [Condition], otherwise: [Stmt]) {
        var failures: [Int] = []
        emitCondition(conditions, failures: &failures)
        let passed = emitJump(.jump)
        failures.forEach(patch)
        emitBlock(otherwise)
        patch(passed)
    }

    private func emitWhile(_ conditions: [Condition], body: [Stmt], target: JumpTarget) {
        if conditions.count == 1, case .boolean(let value) = conditions[0], let registers = orderedLocals(value) {
            emitCountedWhile(registers, body: body, target: target)
            return
        }
        let rawMark = rawTop
        let refMark = refTop
        let start = code.count
        var failures: [Int] = []
        emitCondition(conditions, failures: &failures)
        jumpScopes.append(JumpScope(target: target, refTop: refMark))
        emitBlock(body)
        let scope = jumpScopes.removeLast()
        let bindingRefs = refTop - refMark
        if bindingRefs > 0 {
            scope.continues.forEach(patch)
            emitOp(.clearRefRange, refMark, bindingRefs)
        } else {
            scope.continues.forEach(patch)
        }
        emitJumpBack(.jump, to: start)
        failures.forEach(patch)
        scope.breaks.forEach(patch)
        release(rawMark: rawMark, refMark: refMark)
    }

    private func orderedLocals(_ value: Expr) -> (less: Int, greater: Int, position: Int32)? {
        guard let (left, right, isGreater) = integerOrdering(value), let lhs = localRegister(left), let rhs = localRegister(right) else { return nil }
        return isGreater ? (rhs, lhs, right.position) : (lhs, rhs, right.position)
    }

    private func localRegister(_ expression: Expr) -> Int? {
        guard case .variable(let variable) = expression.kind, !variable.isGlobal, case .slots(let slots)? = locals[ObjectIdentifier(variable)] else { return nil }
        return slots.raw
    }

    private func emitCountedWhile(_ registers: (less: Int, greater: Int, position: Int32), body: [Stmt], target: JumpTarget) {
        let rawMark = rawTop
        let refMark = refTop
        currentPosition = registers.position
        let test = code.count
        let exit = emitJumpIfNotLess(registers.less, registers.greater)
        let start = code.count
        jumpScopes.append(JumpScope(target: target, refTop: refMark))
        emitBlock(body)
        let scope = jumpScopes.removeLast()
        scope.continues.forEach(patch)
        let bindingRefs = refTop - refMark
        if bindingRefs > 0 {
            emitOp(.clearRefRange, refMark, bindingRefs)
        }
        emitLoopEnd(less: registers.less, greater: registers.greater, start: start, test: test)
        patch(exit)
        scope.breaks.forEach(patch)
        release(rawMark: rawMark, refMark: refMark)
    }

    private func emitLoopEnd(less: Int, greater: Int, start: Int, test: Int) {
        if fusesOrderedBranches, let short = Int16(exactly: start - code.count - 1) {
            append(Instruction(.chargedJumpIfLessInt, a: register(less), b: register(greater), c: UInt16(bitPattern: short)))
        } else {
            emitJumpBack(.jump, to: test)
        }
    }

    private func emitRepeat(body: [Stmt], condition: Expr, target: JumpTarget) {
        let start = code.count
        jumpScopes.append(JumpScope(target: target, refTop: refTop))
        emitBlock(body)
        let scope = jumpScopes.removeLast()
        scope.continues.forEach(patch)
        currentPosition = condition.position
        let flag: Int = withTemporaries {
            let slot = allocate(.rawSlot)
            emit(condition, into: slot)
            return slot.raw
        }
        let exit = emitJump(.jumpIfFalse, flag)
        emitJumpBack(.jump, to: start)
        patch(exit)
        scope.breaks.forEach(patch)
    }

    private func emitForRange(_ variable: Variable, _ lower: Expr, _ upper: Expr, inclusive: Bool, body: [Stmt], target: JumpTarget) {
        let rawMark = rawTop
        let refMark = refTop
        let counter = allocate(.rawSlot).raw
        let limit = allocate(.rawSlot).raw
        emit(lower, into: Slots(raw: counter, ref: refTop))
        emit(upper, into: Slots(raw: limit, ref: refTop))
        let valid = allocate(.rawSlot).raw
        emitOp(.leInt, valid, counter, limit)
        let isValid = emitJump(.jumpIfTrue, valid)
        emitOp(.trap, Int(TrapReason.invalidRange.rawValue))
        patch(isValid)

        var entry: Int?
        if !inclusive {
            emitOp(.ltInt, valid, counter, limit)
            entry = emitJump(.jumpIfFalse, valid)
        }
        let start = code.count
        bind(variable, to: Slots(raw: counter, ref: refTop))
        jumpScopes.append(JumpScope(target: target, refTop: refTop))
        emitBlock(body)
        let scope = jumpScopes.removeLast()
        scope.continues.forEach(patch)
        if inclusive {
            emitOp(.eqInt, valid, counter, limit)
            let finished = emitJump(.jumpIfTrue, valid)
            append(Instruction(.addIntImmediate, a: register(counter), b: register(counter), c: 1))
            emitJumpBack(.jump, to: start)
            patch(finished)
        } else {
            append(Instruction(.addIntImmediate, a: register(counter), b: register(counter), c: 1))
            emitLoopBranch(counter: counter, limit: limit, start: start, flag: valid)
        }
        if let entry { patch(entry) }
        scope.breaks.forEach(patch)
        release(rawMark: rawMark, refMark: refMark)
    }

    func emitLoopBranch(counter: Int, limit: Int, start: Int, flag: Int) {
        let distance = start - code.count - 1
        if let short = Int16(exactly: distance) {
            append(Instruction(.jumpIfLessInt, a: register(counter), b: register(limit), c: UInt16(bitPattern: short)))
        } else {
            emitOp(.ltInt, flag, counter, limit)
            let exit = emitJump(.jumpIfFalse, flag)
            emitJumpBack(.jump, to: start)
            patch(exit)
        }
    }

    private func emitForArray(_ variable: Variable, _ array: Expr, body: [Stmt], target: JumpTarget) {
        let rawMark = rawTop
        let refMark = refTop
        currentPosition = array.position
        let sequence = allocate(.refSlot)
        emit(array, into: sequence)
        let index = allocate(.rawSlot).raw
        let count = allocate(.rawSlot).raw
        let flag = allocate(.rawSlot).raw
        emitWide(.loadInt, index, 0)
        emitOp(.arrayCount, count, sequence.ref)
        let layout = module.layouts.layout(of: variable.type)
        let element = allocate(layout)
        bind(variable, to: element)

        let test = code.count
        let exit: Int
        if fusesOrderedBranches {
            exit = emitJumpIfNotLess(index, count)
        } else {
            emitOp(.ltInt, flag, index, count)
            exit = emitJump(.jumpIfFalse, flag)
        }
        let start = code.count
        emitArrayRead(array: sequence.ref, index: index, into: element, layout: layout, taking: false)
        jumpScopes.append(JumpScope(target: target, refTop: refTop))
        emitBlock(body)
        let scope = jumpScopes.removeLast()
        scope.continues.forEach(patch)
        append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
        emitLoopEnd(less: index, greater: count, start: start, test: test)
        patch(exit)
        scope.breaks.forEach(patch)
        release(rawMark: rawMark, refMark: refMark)
    }

    func emitArrayRead(array: Int, index: Int, into target: Slots, layout: Layout, taking: Bool) {
        if layout == .rawSlot {
            emitOp(.arrayGetRaw, target.raw, array, index)
        } else if layout == .refSlot, !taking {
            emitOp(.arrayGetRef, target.ref, array, index)
        } else {
            emitOp(taking && layout.ref > 0 ? .arrayTake : .arrayGet, target.raw, array, index)
            emitOp(.extended, target.ref)
        }
    }

    func emitArrayWrite(array: Int, index: Int, from source: Slots, layout: Layout) {
        if layout == .rawSlot {
            emitOp(.arraySetRaw, array, index, source.raw)
        } else if layout == .refSlot {
            emitOp(.arraySetRef, array, index, source.ref)
        } else {
            emitOp(.arraySet, array, index, source.raw)
            emitOp(.extended, source.ref)
        }
    }

    func emitExit(target: JumpTarget, isBreak: Bool) {
        guard let position = jumpScopes.lastIndex(where: { $0.target === target }) else { return }
        let scopeTop = jumpScopes[position].refTop
        let live = refTop - scopeTop
        if live > 0 {
            emitOp(.clearRefRange, scopeTop, live)
        }
        let jump = emitJump(.jump)
        if isBreak {
            jumpScopes[position].breaks.append(jump)
        } else {
            jumpScopes[position].continues.append(jump)
        }
    }

    private func emitReturn(_ value: Expr?) {
        if isInitializer, function.selfVariable != nil {
            emitInitializerResult()
        } else if let value {
            let layout = module.layouts.layout(of: value.type)
            if layout.total <= 1, writesDestinationLast(value) {
                emit(value, into: resultSlots)
            } else {
                let source = operand(value)
                moveSlots(from: source, to: resultSlots, layout: layout, consuming: false)
            }
        }
        append(Instruction(.ret, a: UInt16(truncatingIfNeeded: keepRefsOnReturn)))
    }

    private func emitSwitch(_ subject: Expr, _ cases: [SwitchCase], target: JumpTarget) {
        let rawMark = rawTop
        let refMark = refTop
        currentPosition = subject.position
        let layout = module.layouts.layout(of: subject.type)
        let value = allocate(layout)
        emit(subject, into: value)
        jumpScopes.append(JumpScope(target: target, refTop: refTop))
        var exits: [Int] = []
        for switchCase in cases {
            exits.append(contentsOf: emitCase(switchCase, value: value, type: subject.type))
        }
        let scope = jumpScopes.removeLast()
        exits.forEach(patch)
        scope.breaks.forEach(patch)
        release(rawMark: rawMark, refMark: refMark)
    }

    private func emitCase(_ switchCase: SwitchCase, value: Slots, type: TypeRef) -> [Int] {
        let rawMark = rawTop
        let refMark = refTop
        declareBindings(of: switchCase)
        var entries: [Int] = []
        var nextCase: [Int] = []
        for (index, pattern) in switchCase.patterns.enumerated() {
            var failures: [Int] = []
            emitPattern(pattern, value: value, type: type, failures: &failures)
            if index == switchCase.patterns.count - 1 {
                nextCase = failures
            } else {
                entries.append(emitJump(.jump))
                failures.forEach(patch)
            }
        }
        entries.forEach(patch)
        if let condition = switchCase.guardCondition {
            currentPosition = condition.position
            let flag: Int = withTemporaries {
                let slot = allocate(.rawSlot)
                emit(condition, into: slot)
                return slot.raw
            }
            nextCase.append(emitJump(.jumpIfFalse, flag))
        }
        emitBlock(switchCase.body)
        let bindingRefs = refTop - refMark
        if bindingRefs > 0 {
            emitOp(.clearRefRange, refMark, bindingRefs)
        }
        let exit = emitJump(.jump)
        nextCase.forEach(patch)
        if bindingRefs > 0 {
            emitOp(.clearRefRange, refMark, bindingRefs)
        }
        rawTop = rawMark
        refTop = refMark
        return [exit]
    }

    private func declareBindings(of switchCase: SwitchCase) {
        func visit(_ pattern: Pattern) {
            switch pattern {
            case .binding(let variable):
                if locals[ObjectIdentifier(variable)] == nil || !isDeclaredInCase(variable) {
                    declared.insert(ObjectIdentifier(variable))
                    _ = allocateVariable(variable, layout: module.layouts.layout(of: variable.type))
                }
            case .enumCase(_, let payload):
                payload.forEach(visit)
            case .optionalSome(let wrapped):
                visit(wrapped)
            default:
                break
            }
        }
        var declared: Set<ObjectIdentifier> = []
        func isDeclaredInCase(_ variable: Variable) -> Bool {
            declared.contains(ObjectIdentifier(variable))
        }
        switchCase.patterns.forEach(visit)
    }

    private func emitPattern(_ pattern: Pattern, value: Slots, type: TypeRef, failures: inout [Int]) {
        switch pattern {
        case .wildcard:
            break
        case .binding(let variable):
            let layout = module.layouts.layout(of: variable.type)
            switch locals[ObjectIdentifier(variable)] {
            case .slots(let slots):
                moveSlots(from: value, to: slots, layout: layout, consuming: false)
            case .boxed(let box):
                writeVariable(variable, Slots(raw: 0, ref: box), from: value, layout: layout)
            case nil:
                break
            }
        case .value(let expected):
            currentPosition = expected.position
            let flag: Int = withTemporaries {
                let result = allocate(.rawSlot).raw
                let candidate = operand(expected)
                emitEquality(type: type, left: value, right: candidate, into: result)
                return result
            }
            failures.append(emitJump(.jumpIfFalse, flag))
        case .range(let lower, let upper, let inclusive):
            let flag: Int = withTemporaries {
                let result = allocate(.rawSlot).raw
                let low = stableOperand(lower, before: [upper])
                let high = operand(upper)
                let compare = rangeComparison(for: type)
                compare(.lessOrEqual, low, high, result)
                let isValid = emitJump(.jumpIfTrue, result)
                emitOp(.trap, Int(TrapReason.invalidRange.rawValue))
                patch(isValid)
                compare(.lessOrEqual, low, value, result)
                let belowRange = emitJump(.jumpIfFalse, result)
                compare(inclusive ? .lessOrEqual : .less, value, high, result)
                patch(belowRange)
                return result
            }
            failures.append(emitJump(.jumpIfFalse, flag))
        case .enumCase(let caseIndex, let payload):
            guard case .enumeration(let declaration) = module.resolved.resolved(type) else { return emitPatternTypeTrap() }
            let flag = allocate(.rawSlot).raw
            let expectedTag = allocate(.rawSlot).raw
            emitWide(.loadInt, expectedTag, caseIndex)
            emitOp(.eqInt, flag, value.raw, expectedTag)
            rawTop -= 2
            failures.append(emitJump(.jumpIfFalse, flag))
            for (index, subpattern) in payload.enumerated() {
                let offset = module.layouts.payloadOffset(declaration, caseIndex: caseIndex, field: index)
                emitPattern(
                    subpattern,
                    value: value.advanced(by: offset),
                    type: declaration.cases[caseIndex].payload[index].type,
                    failures: &failures
                )
            }
        case .optionalSome(let wrapped):
            guard case .optional(let wrappedType) = module.resolved.resolved(type) else { return emitPatternTypeTrap() }
            failures.append(emitJump(.jumpIfFalse, value.raw))
            emitPattern(wrapped, value: value.advanced(by: .rawSlot), type: wrappedType, failures: &failures)
        case .optionalNone:
            failures.append(emitJump(.jumpIfTrue, value.raw))
        }
    }

    private func emitPatternTypeTrap() {
        emitOp(.trap, Int(TrapReason.patternOfAnotherType.rawValue))
    }

    func emitEquality(type: TypeRef, left: Slots, right: Slots, into result: Int) {
        switch module.resolved.resolved(type) {
        case .double, .date:
            emitOp(.eqDouble, result, left.raw, right.raw)
        case .string, .substring, .character:
            emitOp(.stringEqual, result, left.ref, right.ref)
        case .uuid:
            emitOp(.eqInt, result, left.raw, right.raw)
            let highDiffers = emitJump(.jumpIfFalse, result)
            emitOp(.eqInt, result, left.raw + 1, right.raw + 1)
            patch(highDiffers)
        case .structure(let declaration):
            emitEqualityCall(declaration.equality, type: type, left: left, right: right, into: result)
        case .enumeration(let declaration) where declaration.hasPayloads:
            emitEqualityCall(declaration.equality, type: type, left: left, right: right, into: result)
        case .array(let element):
            emitArrayEquality(element: element, left: left.ref, right: right.ref, into: result)
        case .swiftUIValue("Color"):
            emitColorEquality(left: left.ref, right: right.ref, into: result)
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = module.resolved.resolved(pairType) else {
                emitEqualityCall(nil, type: type, left: left, right: right, into: result)
                return
            }
            emitEqualityCall(pair.equality, type: type, left: left, right: right, into: result)
        case .optional(let wrapped):
            emitOp(.eqInt, result, left.raw, right.raw)
            let tagsDiffer = emitJump(.jumpIfFalse, result)
            let bothNil = emitJump(.jumpIfFalse, left.raw)
            emitEquality(type: wrapped, left: left.advanced(by: .rawSlot), right: right.advanced(by: .rawSlot), into: result)
            patch(tagsDiffer)
            patch(bothNil)
        default:
            emitOp(.eqInt, result, left.raw, right.raw)
        }
    }

    @inline(never)
    private func emitColorEquality(left: Int, right: Int, into result: Int) {
        withTemporaries {
            let window = allocate(Layout(raw: 0, ref: 2))
            moveSlots(from: Slots(raw: 0, ref: left), to: window, layout: .refSlot, consuming: false)
            moveSlots(from: Slots(raw: 0, ref: right), to: window.advanced(by: .refSlot), layout: .refSlot, consuming: false)
            emitLibraryInstruction(.colorsEqual, Slots(raw: result, ref: window.ref), window, place: 0)
        }
    }

    @inline(never)
    func emitEqualityCall(_ function: FunctionDecl?, type: TypeRef, left: Slots, right: Slots, into result: Int) {
        guard let function else {
            module.report(.unsupportedType, at: currentPosition, item: "comparing \(module.typeName(of: type)) values, which the resolver did not prepare")
            emitWide(.loadInt, result, 0)
            return
        }
        let size = module.layouts.layout(of: type)
        withTemporaries {
            let window = allocate(size)
            moveSlots(from: left, to: window, layout: size, consuming: false)
            moveSlots(from: right, to: allocate(size), layout: size, consuming: false)
            emitOp(.call, module.index(of: function), window.raw, window.ref)
            rawTop = window.raw
            refTop = window.ref
            emitOp(.moveRaw, result, window.raw)
        }
    }

    @inline(never)
    private func emitArrayEquality(element: TypeRef, left: Int, right: Int, into result: Int) {
        let size = module.layouts.layout(of: element)
        withTemporaries {
            let count = allocate(.rawSlot).raw
            let otherCount = allocate(.rawSlot).raw
            let index = allocate(.rawSlot).raw
            let flag = allocate(.rawSlot).raw
            emitOp(.arrayCount, count, left)
            emitOp(.arrayCount, otherCount, right)
            emitOp(.eqInt, result, count, otherCount)
            let countsDiffer = emitJump(.jumpIfFalse, result)
            emitWide(.loadInt, index, 0)
            let start = code.count
            emitOp(.ltInt, flag, index, count)
            let exhausted = emitJump(.jumpIfFalse, flag)
            withTemporaries {
                let first = allocate(size)
                let second = allocate(size)
                emitArrayRead(array: left, index: index, into: first, layout: size, taking: false)
                emitArrayRead(array: right, index: index, into: second, layout: size, taking: false)
                emitEquality(type: element, left: first, right: second, into: result)
            }
            let mismatch = emitJump(.jumpIfFalse, result)
            append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
            emitJumpBack(.jump, to: start)
            patch(exhausted)
            emitWide(.loadInt, result, 1)
            patch(mismatch)
            patch(countsDiffer)
        }
    }
}
