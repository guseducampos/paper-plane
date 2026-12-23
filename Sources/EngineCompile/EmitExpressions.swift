import EngineBytecode
import EngineIR

extension FunctionEmitter {
    func layout(of expression: Expr) -> Layout {
        module.layouts.layout(of: expression.type)
    }

    func resolved(_ type: TypeRef) -> TypeRef {
        module.resolved.resolved(type)
    }

    func writesDestinationLast(_ expression: Expr) -> Bool {
        switch expression.kind {
        case .integerLiteral, .floatLiteral, .boolLiteral, .stringLiteral, .variable, .field,
             .arithmetic, .comparison, .negate, .logicalNot, .subscriptGet, .call, .closureCall,
             .localCall, .isNil:
            true
        default:
            false
        }
    }

    func mayMutateRegisters(_ expression: Expr) -> Bool {
        expression.mutates { _ in true }
    }

    func operand(_ expression: Expr) -> Slots {
        currentPosition = expression.position
        switch expression.kind {
        case .variable(let variable):
            if case .slots(let slots)? = locals[ObjectIdentifier(variable)], !variable.isGlobal {
                return slots
            }
        case .field(let base, let index):
            if case .structure(let structure) = resolved(base.type), case .stateValue(let box) = base.kind {
                return boxFieldOperand(box, offset: module.layouts.fieldOffset(structure, index), layout: layout(of: expression))
            }
            if case .structure(let structure) = resolved(base.type), structure.isClass {
                return boxFieldOperand(base, offset: module.layouts.fieldOffset(structure, index), layout: layout(of: expression))
            }
            if case .structure(let structure) = resolved(base.type) {
                return operand(base).advanced(by: module.layouts.fieldOffset(structure, index))
            }
        case .forceUnwrap(let value):
            let source = operand(value)
            emitUnwrapCheck(source)
            return source.advanced(by: .rawSlot)
        case .call(let target, let arguments):
            return emitCall(target, arguments)
        default:
            break
        }
        let temporary = allocate(layout(of: expression))
        emit(expression, into: temporary)
        return temporary
    }

    private func boxFieldOperand(_ box: Expr, offset: Layout, layout size: Layout) -> Slots {
        let source = operand(box).ref
        let temporary = allocate(size)
        loadBoxField(source, offset: offset, into: temporary, layout: size, taking: false)
        return temporary
    }

    func stableOperand(_ expression: Expr, before later: [Expr]) -> Slots {
        guard later.contains(where: mayMutateRegisters) else { return operand(expression) }
        let temporary = allocate(layout(of: expression))
        emit(expression, into: temporary)
        return temporary
    }

    func emitUnwrapCheck(_ optional: Slots) {
        let present = emitJump(.jumpIfTrue, optional.raw)
        emitOp(.trap, Int(TrapReason.nilUnwrap.rawValue))
        patch(present)
    }

    func emit(_ expression: Expr, into target: Slots) {
        module.countEmittedExpression()
        guard !module.shouldAbandonEmission else { return }
        currentPosition = expression.position
        switch expression.kind {
        case .integerLiteral(let integer, let floating):
            emitIntegerLiteral(integer, floating, type: expression.type, into: target, position: expression.position)
        case .floatLiteral(let value):
            emitWide(.loadRawConstant, target.raw, module.constant(bits(value)))
        case .boolLiteral(let value):
            emitWide(.loadInt, target.raw, value ? 1 : 0)
        case .stringLiteral(let value):
            emitWide(.loadString, target.ref, module.string(value))
        case .nilLiteral:
            emitWide(.loadInt, target.raw, 0)
        case .interpolation(let parts):
            emitInterpolation(parts, into: target.ref)
        case .variable(let variable):
            emitVariableRead(variable, into: target, layout: layout(of: expression))
        case .field:
            moveSlots(from: operand(expression), to: target, layout: layout(of: expression), consuming: false)
        case .structInit(let structure, let values):
            for index in evaluationOrder(of: values) {
                let slots = target.advanced(by: module.layouts.fieldOffset(structure, index))
                withTemporaries { emit(values[index], into: slots) }
            }
        case .enumCase(let enumeration, let caseIndex, let values):
            emitWide(.loadInt, target.raw, caseIndex)
            for (index, value) in values.enumerated() {
                let offset = module.layouts.payloadOffset(enumeration, caseIndex: caseIndex, field: index)
                emit(value, into: target.advanced(by: offset))
            }
        case .call(let function, let arguments):
            let result = emitCall(function, arguments)
            moveSlots(from: result, to: target, layout: layout(of: expression), consuming: true)
            rewind(to: result)
        case .mutatingCall(let function, let place, let arguments):
            emitMutatingCall(function, place, arguments, into: target)
        case .localCall(let variable, let function, let arguments):
            emitLocalCall(variable, function, arguments, into: target, layout: layout(of: expression))
        case .closureCall(let callee, let arguments):
            if case .function(let parameters, _) = resolved(callee.type) {
                requireSharedRepresentations(arguments, parameters)
            }
            let closure = stableOperand(callee, before: arguments)
            let result = emitClosureCall(closure.ref, arguments, resultLayout: layout(of: expression))
            moveSlots(from: result, to: target, layout: layout(of: expression), consuming: true)
            rewind(to: result)
        case .closure(let function), .functionReference(let function):
            requireSharedRepresentation(of: function, as: expression)
            emitClosure(function, into: target.ref)
        case .builtin(let builtin, let arguments):
            emitBuiltin(builtin, arguments, type: expression.type, into: target)
        case .arithmetic(let name, let left, let right):
            emitArithmetic(name, left, right, type: expression.type, into: target)
        case .comparison(let name, let left, let right):
            emitComparison(name, left, right, into: target.raw)
        case .isNil(let value, let negated):
            let source = operand(value)
            emitOp(negated ? .moveRaw : .notBool, target.raw, source.raw)
        case .negate(let value):
            let source = operand(value)
            emitOp(resolved(expression.type) == .double ? .negDouble : .negInt, target.raw, source.raw)
        case .logicalNot(let value):
            emitOp(.notBool, target.raw, operand(value).raw)
        case .logicalAnd(let left, let right):
            emit(left, into: target)
            let shortCircuit = emitJump(.jumpIfFalse, target.raw)
            emit(right, into: target)
            patch(shortCircuit)
        case .logicalOr(let left, let right):
            emit(left, into: target)
            let shortCircuit = emitJump(.jumpIfTrue, target.raw)
            emit(right, into: target)
            patch(shortCircuit)
        case .ternary(let condition, let then, let otherwise):
            let elseBranch: Int
            if let (left, right, isGreater) = integerOrdering(condition) {
                let lhs = stableOperand(left, before: [right]).raw
                let rhs = operand(right).raw
                elseBranch = isGreater ? emitJumpIfNotLess(rhs, lhs) : emitJumpIfNotLess(lhs, rhs)
            } else {
                elseBranch = emitJump(.jumpIfFalse, operand(condition).raw)
            }
            emit(then, into: target)
            let end = emitJump(.jump)
            patch(elseBranch)
            emit(otherwise, into: target)
            patch(end)
        case .nilCoalesce(let left, let right):
            let source = operand(left)
            let isNil = emitJump(.jumpIfFalse, source.raw)
            moveSlots(from: source.advanced(by: .rawSlot), to: target, layout: layout(of: expression), consuming: false)
            let end = emitJump(.jump)
            patch(isNil)
            emit(right, into: target)
            patch(end)
        case .optionalFallback(let left, let right):
            let source = operand(left)
            let isNil = emitJump(.jumpIfFalse, source.raw)
            moveSlots(from: source, to: target, layout: layout(of: expression), consuming: false)
            let end = emitJump(.jump)
            patch(isNil)
            emit(right, into: target)
            patch(end)
        case .forceUnwrap:
            moveSlots(from: operand(expression), to: target, layout: layout(of: expression), consuming: false)
        case .optionalWrap(let value):
            emitWide(.loadInt, target.raw, 1)
            emit(value, into: target.advanced(by: .rawSlot))
        case .optionalChain(let base, let binding, let body):
            emitOptionalChain(base, binding, body, into: target)
        case .view(let api, let arguments):
            emitView(api: api, arguments, into: target.ref)
        case .stateValue(let box):
            let source = operand(box).ref
            let size = layout(of: expression)
            for offset in 0..<size.raw {
                emitOp(.boxLoadRaw, target.raw + offset, source, offset)
            }
            for offset in 0..<size.ref {
                emitOp(.boxLoadRef, target.ref + offset, source, offset)
            }
        case .bindingValue(let binding):
            let source = operand(binding).ref
            let size = layout(of: expression)
            emitBinding(.read, target.raw, target.ref, source, size.raw, size.ref)
        case .projection(let base, let steps):
            emitProjection(base, steps, into: target.ref)
        case .constantBinding(let value):
            let size = layout(of: value)
            let source = allocate(size)
            emit(value, into: source)
            emitBinding(.makeConstant, target.ref, source.raw, source.ref, size.raw, size.ref)
        case .stateSlot(let index, let defaultValue, let declared):
            emitStateSlot(index: module.stateSlot(index, declaredBy: declared), defaultValue, into: target.ref)
        case .viewScope(let site, let inner):
            emitWide(.viewEnter, 0, site)
            emit(inner, into: target)
            emitOp(.viewExit)
        case .keyedViewScope(let key, let inner):
            emitKeyedViewScope(key, inner, into: target)
        case .forEachViews(let element, let source, let id, let idKind, let body):
            emitForEachViews(element, source, id: id, idKind: idKind, body: body, into: target.ref)
        case .lazyForEachViews(let rows):
            emitLazyForEachViews(rows, into: target.ref)
        case .lazyRow(let rows):
            emitLazyRow(rows, into: target.ref)
        case .viewStatements(let body, let result):
            bind(result, to: target)
            emitBlock(body)
        case .arrayLiteral(let values):
            emitArrayLiteral(values, type: expression.type, into: target.ref)
        case .subscriptGet:
            emitSubscriptRead(expression, into: target)
        case .fieldDefault(let field):
            if let value = field.defaultValue {
                emit(value, into: target)
            }
        case .defaultArgument(let value):
            emit(value, into: target)
        case .checkedCall(let call, let failed):
            emitCheckedCall(call, failed: failed, into: target)
        case .optionalTry(let value, let recover):
            emitOptionalTry(value, recover: recover, into: target)
        case .forcedTry(let value):
            errorExits.append(.trap(.errorNotHandled))
            emit(value, into: target)
            errorExits.removeLast()
        }
    }

    private func emitSubscriptRead(_ expression: Expr, into target: Slots) {
        let size = layout(of: expression)
        let place = preparePlace(expression, stableIndices: mayMutateRegisters(expression))
        currentPosition = expression.position
        guard case .element(let base, let index) = place else {
            withRead(place, layout: size) { moveSlots(from: $0, to: target, layout: size, consuming: false) }
            return
        }
        withRead(base, layout: .refSlot) { array in
            emitArrayRead(array: array.ref, index: index, into: target, layout: size, taking: false)
        }
    }

    func evaluationOrder(of values: [Expr]) -> [Int] {
        var explicit: [Int] = []
        var defaultArguments: [Int] = []
        var initializerDefaults: [Int] = []
        for (index, value) in values.enumerated() {
            switch value.kind {
            case .defaultArgument: defaultArguments.append(index)
            case .fieldDefault: initializerDefaults.append(index)
            default: explicit.append(index)
            }
        }
        return explicit + defaultArguments + initializerDefaults
    }

    private func emitOptionalChain(_ base: Expr, _ binding: Variable, _ body: Expr, into target: Slots) {
        func emitBranches(_ optional: Slots) {
            let isNil = emitJump(.jumpIfFalse, optional.raw)
            bind(binding, to: optional.advanced(by: .rawSlot))
            emit(body, into: target)
            let end = emitJump(.jump)
            patch(isNil)
            emitWide(.loadInt, target.raw, 0)
            patch(end)
        }
        if body.mutates(where: { $0.rootVariable === binding }) {
            reportOverlappingAccess(to: base, from: [.expression(body)])
            withAccess(preparePlace(base, stableIndices: true), layout: layout(of: base), spansUserCode: true, emitBranches)
        } else {
            emitBranches(stableOperand(base, before: [body]))
        }
    }

    private func emitIntegerLiteral(_ integer: Int?, _ floating: Double, type: TypeRef, into target: Slots, position: Int32) {
        if resolved(type) == .double {
            emitWide(.loadRawConstant, target.raw, module.constant(bits(floating)))
            return
        }
        guard let integer else {
            module.report(.typeMismatch, at: position, item: "integer literal overflows Int")
            return
        }
        if let small = Int32(exactly: integer) {
            emitWide(.loadInt, target.raw, Int(small))
        } else {
            emitWide(.loadRawConstant, target.raw, module.constant(integer))
        }
    }

    private func bits(_ value: Double) -> Int {
        Int(Int64(bitPattern: value.bitPattern))
    }

    func emitVariableRead(_ variable: Variable, into target: Slots, layout: Layout) {
        if variable.isGlobal {
            emitWide(.globalCheckAccess, 0, module.globalAccessIndex(for: variable))
            let global = module.globalSlots(for: variable)
            for offset in 0..<layout.raw {
                emitWide(.globalLoadRaw, target.raw + offset, global.raw + offset)
            }
            let isNilable = module.layouts.canHoldNilReference(variable.type)
            if isNilable {
                emitWide(.globalRequireInitialized, 0, module.globalAccessIndex(for: variable))
            }
            let load: Opcode = isNilable ? .globalLoadNilableRef : .globalLoadRef
            for offset in 0..<layout.ref {
                emitWide(load, target.ref + offset, global.ref + offset)
            }
            return
        }
        switch locals[ObjectIdentifier(variable)] {
        case .slots(let slots):
            moveSlots(from: slots, to: target, layout: layout, consuming: false)
        case .boxed(let box):
            for offset in 0..<layout.raw {
                emitOp(.boxLoadRaw, target.raw + offset, box, offset)
            }
            for offset in 0..<layout.ref {
                emitOp(.boxLoadRef, target.ref + offset, box, offset)
            }
        case nil:
            if let local = variable.localFunction {
                emitClosure(local, into: target.ref)
            }
        }
    }

    private func rewind(to window: Slots) {
        rawTop = window.raw
        refTop = window.ref
    }

    private func parameterLayouts(_ function: FunctionDecl) -> Layout {
        var total = Layout.empty
        for parameter in function.parameters {
            total = total + module.layouts.layout(of: parameter.variable.type)
        }
        return total
    }

    private func emitArguments(_ arguments: [Expr]) -> Slots {
        let window = Slots(raw: rawTop, ref: refTop)
        let slots = arguments.map { allocate(layout(of: $0)) }
        for index in evaluationOrder(of: arguments) {
            withTemporaries { emit(arguments[index], into: slots[index]) }
        }
        return window
    }

    func emitCall(_ function: FunctionDecl, _ arguments: [Expr]) -> Slots {
        refuseUncheckedThrowingCall(function)
        let position = currentPosition
        requireSharedRepresentations(arguments, callParameterTypes(function))
        let window = emitArguments(arguments)
        currentPosition = position
        emitOp(.call, module.index(of: function), window.raw, window.ref)
        rawTop = window.raw
        refTop = window.ref
        return allocate(module.layouts.layout(of: function.result))
    }

    private func callParameterTypes(_ function: FunctionDecl) -> [TypeRef] {
        let parameters = function.parameters.map(\.variable.type)
        guard let selfVariable = function.selfVariable, !(function.name == "init") else { return parameters }
        return [selfVariable.type] + parameters
    }

    func requireSharedRepresentations(_ arguments: [Expr], _ parameters: [TypeRef]) {
        guard arguments.count == parameters.count else {
            module.report(.typeMismatch, at: arguments.first?.position ?? currentPosition, item: "\(arguments.count) arguments passed to \(parameters.count) parameters")
            return
        }
        for (argument, parameter) in zip(arguments, parameters) where !module.layouts.sharesRepresentation(argument.type, parameter) {
            module.report(.typeMismatch, at: argument.position, item: "a value whose type does not match the parameter it is passed to")
            return
        }
    }

    private func requireSharedRepresentation(of function: FunctionDecl, as closure: Expr) {
        if !module.layouts.sharesRepresentation(function.functionType, closure.type) {
            module.report(.typeMismatch, at: closure.position, item: "a closure whose parameters or result do not match the type it is used as")
        }
    }

    private func emitClosureCall(_ closure: Int, _ arguments: [Expr], resultLayout: Layout) -> Slots {
        let position = currentPosition
        let window = emitArguments(arguments)
        currentPosition = position
        emitOp(.callClosure, closure, window.raw, window.ref)
        rawTop = window.raw
        refTop = window.ref
        return allocate(resultLayout)
    }

    private func emitLocalCall(_ variable: Variable, _ function: FunctionDecl, _ arguments: [Expr], into target: Slots, layout: Layout) {
        let result: Slots
        if function.isStaticallyCallable {
            result = emitCall(function, arguments)
        } else {
            if case .function(let parameters, _) = resolved(variable.type) {
                requireSharedRepresentations(arguments, parameters)
            } else {
                module.report(.typeMismatch, at: currentPosition, item: "a call of \(variable.name), which does not hold a function")
            }
            let closure = allocate(.refSlot)
            emitVariableRead(variable, into: closure, layout: .refSlot)
            result = emitClosureCall(closure.ref, arguments, resultLayout: layout)
        }
        moveSlots(from: result, to: target, layout: layout, consuming: true)
        rewind(to: result)
    }

    func emitClosure(_ function: FunctionDecl, into target: Int) {
        var rawSources: [UInt16] = []
        var refSources: [UInt16] = []
        for variable in capturedVariables(of: function) {
            switch locals[ObjectIdentifier(variable)] {
            case .slots(let slots):
                let size = module.layouts.layout(of: variable.type)
                rawSources.append(contentsOf: (0..<size.raw).map { register(slots.raw + $0) })
                refSources.append(contentsOf: (0..<size.ref).map { register(slots.ref + $0) })
            case .boxed(let box):
                refSources.append(register(box))
            case nil:
                module.report(.internalError, at: currentPosition, item: "a capture of \(variable.name) by \(function.name) that has no value where the closure is made, which the resolver did not prepare")
            }
        }
        let captures = module.captureLayout(rawSources: rawSources, refSources: refSources)
        emitOp(.makeClosure, target, module.index(of: function), captures)
    }

    private func emitStateSlot(index: Int, _ defaultValue: Expr, into target: Int) {
        let found = allocate(.rawSlot).raw
        emitOp(.viewStateLoad, target, found, index)
        let existing = emitJump(.jumpIfTrue, found)
        let size = layout(of: defaultValue)
        let value = allocate(size)
        emit(defaultValue, into: value)
        emitOp(.newBox, target, size.raw, size.ref)
        storeBox(target, from: value, layout: size)
        emitOp(.viewStateStore, target, 0, index)
        patch(existing)
    }

    private func emitView(api: Int, _ arguments: [Expr?], into target: Int) {
        let viewPosition = currentPosition
        let kinds = arguments.map { argument in argument.map { viewArgumentKind(of: $0.type) } }
        let size = arguments.compactMap { $0 }.reduce(Layout.empty) { $0 + layout(of: $1) }
        let base = allocate(size)
        var next = base
        for argument in arguments.compactMap({ $0 }) {
            emit(argument, into: next)
            next = next.advanced(by: layout(of: argument))
        }
        if api == closedRangeViewAPI, let lower = arguments.first ?? nil {
            emitRangeCheck(lower: base.raw, upper: base.raw + 1, isDouble: resolved(lower.type) == .double || resolved(lower.type) == .date)
        }
        emitOp(.makeView, target, base.raw, base.ref)
        emitOp(.extended, module.viewLayout(api: api, arguments: kinds, position: viewPosition))
    }

    private func viewArgumentKind(of type: TypeRef) -> ViewArgumentKind {
        switch resolved(type) {
        case .double: .double
        case .date: .date
        case .int: .int
        case .bool: .bool
        case .string, .character, .substring: .string
        case .array(let element) where resolved(element) == .double: .numbers
        case .array(let element) where resolved(element) == .int: .integers
        case .array: .views
        case .function: .action
        case .stateBox(let value) where resolved(value) == .bool: .boolBinding
        case .stateBox(let value) where resolved(value) == .string: .stringBinding
        case .stateBox(let value) where resolved(value) == .int: .intBinding
        case .stateBox(let value) where resolved(value) == .double: .doubleBinding
        case .stateBox(let value) where resolved(value) == .date: .dateBinding
        case .stateBox(let value) where resolved(value) == .optional(.int): .optionalIntBinding
        case .stateBox(let value) where resolved(value) == .optional(.double): .optionalDoubleBinding
        case .stateBox(let value) where resolved(value) == .optional(.date): .optionalDateBinding
        case .view, .swiftUIValue: .view
        default: unexpectedViewArgumentKind(type)
        }
    }

    @inline(never)
    private func emitRangeCheck(lower: Int, upper: Int, isDouble: Bool) {
        let flag = allocate(.rawSlot).raw
        emitOp(isDouble ? .leDouble : .leInt, flag, lower, upper)
        let isValid = emitJump(.jumpIfTrue, flag)
        emitOp(.trap, Int(TrapReason.invalidRange.rawValue))
        patch(isValid)
    }

    private func emitInterpolation(_ parts: [Expr], into target: Int) {
        let base = allocate(Layout(raw: 0, ref: parts.count)).ref
        for (index, part) in parts.enumerated() {
            emitStringForm(of: part, into: base + index)
        }
        emitOp(.concat, target, base, parts.count)
    }

    private func unexpectedViewArgumentKind(_ type: TypeRef) -> ViewArgumentKind {
        reportUnexpectedType("view argument", resolved(type))
        return .view
    }

    func reportUnexpectedType(_ operation: String, _ type: TypeRef) {
        module.report(.typeMismatch, at: currentPosition, item: "the compiler has no \(operation) for a value of type \(type), which only a resolver bug can produce")
    }

    func isTextual(_ type: TypeRef) -> Bool {
        switch type {
        case .string, .substring, .character: true
        default: false
        }
    }

    func emitStringForm(of value: Expr, into target: Int) {
        if isTextual(resolved(value.type)) {
            emit(value, into: Slots(raw: rawTop, ref: target))
            return
        }
        let source = operand(value)
        emitOp(.describe, target, source.raw, source.ref)
        emitOp(.extended, module.descriptor(for: value.type))
    }

    private func emitForEachViews(_ element: Variable, _ source: ForEachSource, id: Expr, idKind: Int, body: [Expr], into target: Int) {
        let rawMark = rawTop
        let refMark = refTop
        let rows = allocate(.refSlot).ref
        emitOp(.newArray, rows, 0, 1)
        let isText = isTextual(resolved(id.type))
        let rowKinds: [ViewArgumentKind?] = [isText ? .string : .int, .views, .int]
        let rowLayout = module.viewLayout(api: forEachElementAPI, arguments: rowKinds)
        emitForEachLoop(element, source) {
            let rowRawMark = rawTop
            let rowRefMark = refTop
            let row = emitRow(id: id, idKind: idKind, body: body, isText: isText, layout: rowLayout, extraRaw: [])
            emitOp(.arrayAppend, rows, row.raw, row.ref)
            release(rawMark: rowRawMark, refMark: rowRefMark)
        }
        emitOp(.makeView, target, rawTop, rows)
        emitOp(.extended, module.viewLayout(api: forEachViewAPI, arguments: [.views]))
        release(rawMark: rawMark, refMark: refMark)
    }

    func emitRow(id: Expr, idKind: Int, body: [Expr], isText: Bool, layout rowLayout: Int, extraRaw: [Int]) -> Slots {
        let keyRaw = isText ? 0 : 1
        let base = allocate(Layout(raw: keyRaw + 1 + extraRaw.count, ref: isText ? 2 : 1))
        emit(id, into: base)
        emitWide(.loadInt, base.raw + keyRaw, idKind)
        for (offset, source) in extraRaw.enumerated() {
            emitOp(.moveRaw, base.raw + keyRaw + 1 + offset, source)
        }
        emitOp(.viewEnterKey, isText ? base.ref : base.raw, isText ? 1 : 0)
        emitRowViews(body, into: isText ? base.ref + 1 : base.ref)
        emitOp(.viewExit)
        let row = allocate(.refSlot)
        emitOp(.makeView, row.ref, base.raw, base.ref)
        emitOp(.extended, rowLayout)
        return row
    }

    private func emitKeyedViewScope(_ key: Expr, _ inner: Expr, into target: Slots) {
        let rawMark = rawTop
        let refMark = refTop
        let slot = allocate(.rawSlot)
        emit(key, into: slot)
        emitOp(.viewEnterKey, slot.raw, 0)
        release(rawMark: rawMark, refMark: refMark)
        emit(inner, into: target)
        emitOp(.viewExit)
    }

    private func emitRowViews(_ body: [Expr], into target: Int) {
        if body.count == 1, let only = body.first, case .array = resolved(only.type) {
            emit(only, into: Slots(raw: rawTop, ref: target))
            return
        }
        emitArrayLiteral(body, type: .array(.view), into: target)
    }

    private func emitForEachLoop(_ element: Variable, _ source: ForEachSource, body: () -> Void) {
        let index = allocate(.rawSlot).raw
        let limit = allocate(.rawSlot).raw
        let flag = allocate(.rawSlot).raw
        switch source {
        case .array(let array):
            let sequence = allocate(.refSlot)
            emit(array, into: sequence)
            emitWide(.loadInt, index, 0)
            emitOp(.arrayCount, limit, sequence.ref)
            let layout = module.layouts.layout(of: element.type)
            let value = allocate(layout)
            bind(element, to: value)
            let start = code.count
            emitOp(.ltInt, flag, index, limit)
            let exit = emitJump(.jumpIfFalse, flag)
            emitArrayRead(array: sequence.ref, index: index, into: value, layout: layout, taking: false)
            body()
            append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
            emitJumpBack(.jump, to: start)
            patch(exit)
        case .range(let lower, let upper, let inclusive):
            emit(lower, into: Slots(raw: index, ref: refTop))
            emit(upper, into: Slots(raw: limit, ref: refTop))
            emitOp(.leInt, flag, index, limit)
            let isValid = emitJump(.jumpIfTrue, flag)
            emitOp(.trap, Int(TrapReason.invalidRange.rawValue))
            patch(isValid)
            bind(element, to: Slots(raw: index, ref: refTop))
            var entry: Int?
            if !inclusive {
                emitOp(.ltInt, flag, index, limit)
                entry = emitJump(.jumpIfFalse, flag)
            }
            let start = code.count
            body()
            if inclusive {
                emitOp(.eqInt, flag, index, limit)
                let finished = emitJump(.jumpIfTrue, flag)
                append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
                emitJumpBack(.jump, to: start)
                patch(finished)
            } else {
                append(Instruction(.addIntImmediate, a: register(index), b: register(index), c: 1))
                emitLoopBranch(counter: index, limit: limit, start: start, flag: flag)
            }
            if let entry { patch(entry) }
        }
    }

    private func emitArrayLiteral(_ values: [Expr], type: TypeRef, into target: Int) {
        guard case .array(let element) = resolved(type) else { return }
        let stride = module.layouts.layout(of: element)
        let array = allocate(.refSlot).ref
        emitOp(.newArray, array, stride.raw, stride.ref)
        for value in values {
            let rawMark = rawTop
            let refMark = refTop
            let slots = allocate(stride)
            emit(value, into: slots)
            emitOp(.arrayAppend, array, slots.raw, slots.ref)
            release(rawMark: rawMark, refMark: refMark)
        }
        emitOp(.takeRef, target, array)
    }

    private func emitArithmetic(_ name: ArithmeticOperator, _ left: Expr, _ right: Expr, type: TypeRef, into target: Slots) {
        let operandType = resolved(type)
        if isTextual(operandType) {
            emitInterpolationLikeConcat(left, right, into: target.ref)
            return
        }
        if case .array = operandType {
            emitBuiltin(.library(.arrayConcat), [left, right], type: type, into: target)
            return
        }
        guard operandType == .int || operandType == .double else {
            reportUnexpectedType("arithmetic", operandType)
            return
        }
        if operandType == .int, let immediate = smallImmediate(name, right) {
            let source = operand(left)
            currentPosition = right.position
            append(Instruction(.addIntImmediate, a: register(target.raw), b: register(source.raw), c: UInt16(bitPattern: immediate)))
            return
        }
        let lhs = stableOperand(left, before: [right])
        let rhs = operand(right)
        emitOp(arithmeticOpcode(name, isDouble: operandType == .double), target.raw, lhs.raw, rhs.raw)
    }

    func integerOrdering(_ condition: Expr) -> (left: Expr, right: Expr, isGreater: Bool)? {
        guard fusesOrderedBranches, case .comparison(let name, let left, let right) = condition.kind, resolved(left.type) == .int else { return nil }
        switch name {
        case .less: return (left, right, false)
        case .greater: return (left, right, true)
        default: return nil
        }
    }

    func smallImmediate(_ name: ArithmeticOperator, _ right: Expr) -> Int16? {
        guard case .integerLiteral(let value?, _) = right.kind else { return nil }
        switch name {
        case .add: return Int16(exactly: value)
        case .subtract:
            let negated = 0.subtractingReportingOverflow(value)
            return negated.overflow ? nil : Int16(exactly: negated.partialValue)
        default: return nil
        }
    }

    func arithmeticOpcode(_ name: ArithmeticOperator, isDouble: Bool) -> Opcode {
        switch (name, isDouble) {
        case (.add, false): .addInt
        case (.subtract, false): .subInt
        case (.multiply, false): .mulInt
        case (.divide, false): .divInt
        case (.remainder, _): .remInt
        case (.add, true): .addDouble
        case (.subtract, true): .subDouble
        case (.multiply, true): .mulDouble
        case (.divide, true): .divDouble
        }
    }

    private func emitInterpolationLikeConcat(_ left: Expr, _ right: Expr, into target: Int) {
        let base = allocate(Layout(raw: 0, ref: 2)).ref
        emit(left, into: Slots(raw: rawTop, ref: base))
        emit(right, into: Slots(raw: rawTop, ref: base + 1))
        emitOp(.concat, target, base, 2)
    }

    private func emitComparison(_ name: ComparisonOperator, _ left: Expr, _ right: Expr, into target: Int) {
        let lhs = stableOperand(left, before: [right])
        let rhs = operand(right)
        if name != .equal, name != .notEqual, let ordering = orderingOperands(of: left.type) {
            emitOrderingCall(ordering, name, type: left.type, left: lhs, right: rhs, into: target)
            return
        }
        switch resolved(left.type) {
        case .optional, .uuid, .structure, .array, .sequence(.dictionary, _), .swiftUIValue:
            let matched = allocate(.rawSlot).raw
            emitEquality(type: left.type, left: lhs, right: rhs, into: matched)
            if case .notEqual = name {
                emitOp(.notBool, target, matched)
            } else {
                emitOp(.moveRaw, target, matched)
            }
        case .double, .date:
            emitNumericComparison(name, lhs.raw, rhs.raw, into: target, equal: .eqDouble, notEqual: .neDouble, less: .ltDouble, lessOrEqual: .leDouble)
        case .string, .substring, .character:
            emitStringComparison(name, lhs.ref, rhs.ref, into: target)
        case .enumeration(let declaration) where declaration.hasPayloads:
            let matched = allocate(.rawSlot).raw
            emitEquality(type: left.type, left: lhs, right: rhs, into: matched)
            emitOp(name == .notEqual ? .notBool : .moveRaw, target, matched)
        default:
            emitNumericComparison(name, lhs.raw, rhs.raw, into: target, equal: .eqInt, notEqual: .neInt, less: .ltInt, lessOrEqual: .leInt)
        }
    }

    private func orderingOperands(of type: TypeRef) -> OrderingFunctions?? {
        switch resolved(type) {
        case .structure(let declaration): .some(declaration.ordering)
        case .enumeration(let declaration) where declaration.hasPayloads || declaration.ordering != nil: .some(declaration.ordering)
        default: nil
        }
    }

    @inline(never)
    private func emitOrderingCall(_ ordering: OrderingFunctions?, _ name: ComparisonOperator, type: TypeRef, left: Slots, right: Slots, into target: Int) {
        guard let function = ordering?.function(for: name) else {
            module.report(.unsupportedType, at: currentPosition, item: "ordering \(module.typeName(of: type)) values, which the resolver did not prepare")
            emitWide(.loadInt, target, 0)
            return
        }
        emitEqualityCall(function, type: type, left: left, right: right, into: target)
    }

    private func emitNumericComparison(
        _ name: ComparisonOperator,
        _ left: Int,
        _ right: Int,
        into target: Int,
        equal: Opcode,
        notEqual: Opcode,
        less: Opcode,
        lessOrEqual: Opcode
    ) {
        switch name {
        case .equal: emitOp(equal, target, left, right)
        case .notEqual: emitOp(notEqual, target, left, right)
        case .less: emitOp(less, target, left, right)
        case .lessOrEqual: emitOp(lessOrEqual, target, left, right)
        case .greater: emitOp(less, target, right, left)
        case .greaterOrEqual: emitOp(lessOrEqual, target, right, left)
        }
    }

    func emitStringComparison(_ name: ComparisonOperator, _ left: Int, _ right: Int, into target: Int) {
        switch name {
        case .equal:
            emitOp(.stringEqual, target, left, right)
        case .notEqual:
            emitOp(.stringEqual, target, left, right)
            emitOp(.notBool, target, target)
        case .less:
            emitOp(.stringLess, target, left, right)
        case .greater:
            emitOp(.stringLess, target, right, left)
        case .lessOrEqual:
            emitOp(.stringLess, target, right, left)
            emitOp(.notBool, target, target)
        case .greaterOrEqual:
            emitOp(.stringLess, target, left, right)
            emitOp(.notBool, target, target)
        }
    }
}
