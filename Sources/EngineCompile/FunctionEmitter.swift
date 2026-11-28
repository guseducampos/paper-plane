import EngineBytecode
import EngineDiagnostics
import EngineIR

enum LocalStorage {
    case slots(Slots)
    case boxed(Int)
}

enum ErrorExit {
    case jump(JumpTarget)
    case trap(TrapReason)
}

struct JumpScope {
    let target: JumpTarget
    let refTop: Int
    var breaks: [Int] = []
    var continues: [Int] = []
}

final class FunctionEmitter {
    let module: ModuleCompiler
    let function: FunctionDecl
    let fusesOrderedBranches: Bool
    private(set) var hasFarOrderedBranch = false

    var code: [Instruction] = []
    var positions: [Int32] = []
    var currentPosition: Int32
    var rawTop = 0
    var refTop = 0
    var rawPeak = 0
    var refPeak = 0
    var locals: [ObjectIdentifier: LocalStorage] = [:]
    var jumpScopes: [JumpScope] = []
    var resultSlots = Slots(raw: 0, ref: 0)
    var keepRefsOnReturn = 0
    var hasOverflowed = false
    var selfClosureSlot: Int?
    var errorExits: [ErrorExit] = []
    var checkedCallee: ObjectIdentifier?
    var checkedFailure: Expr?
    var abandonedChangeFlag: Int?
    var userCodeAccessDepth = 0
    var storageNotedByItsFirstLoad: Int?

    init(module: ModuleCompiler, function: FunctionDecl, fusesOrderedBranches: Bool = true) {
        self.module = module
        self.function = function
        self.fusesOrderedBranches = fusesOrderedBranches
        currentPosition = function.position
    }

    var isInitializer: Bool {
        function.name == "init" && function.selfVariable != nil
    }

    func compile() -> FunctionCode {
        let selfLayout = prepareParameters()
        let capturesStart = Slots(raw: rawTop, ref: refTop)
        prepareCaptures()
        let resultLayout = module.layouts.layout(of: function.result)
        resultSlots = function.isMutating ? Slots(raw: selfLayout.raw, ref: selfLayout.ref) : Slots(raw: 0, ref: 0)
        keepRefsOnReturn = resultSlots.ref + resultLayout.ref
        reserve(Layout(raw: resultSlots.raw + resultLayout.raw - rawTop, ref: resultSlots.ref + resultLayout.ref - refTop))

        if isInitializer {
            prepareInitializerSelf()
        }
        emitBlock(function.body)
        emitImplicitReturn()

        if hasOverflowed {
            module.report(.unsupportedSyntax, at: function.position, item: "function \(function.name) needs too many registers")
        }
        return FunctionCode(
            name: function.name,
            code: code,
            positions: positions,
            rawSlots: rawPeak,
            refSlots: refPeak,
            captureRawStart: capturesStart.raw,
            captureRefStart: capturesStart.ref,
            selfClosureSlot: selfClosureSlot
        )
    }

    private func reserve(_ extra: Layout) {
        if extra.raw > 0 || extra.ref > 0 {
            let top = Slots(raw: rawTop, ref: refTop)
            _ = allocate(Layout(raw: max(extra.raw, 0), ref: max(extra.ref, 0)))
            rawTop = top.raw
            refTop = top.ref
        }
    }

    private func prepareParameters() -> Layout {
        var selfLayout = Layout.empty
        if let selfVariable = function.selfVariable, !isInitializer {
            selfLayout = module.layouts.layout(of: selfVariable.type)
            bind(selfVariable, to: allocate(selfLayout))
        }
        for parameter in function.parameters {
            bind(parameter.variable, to: allocate(module.layouts.layout(of: parameter.variable.type)))
        }
        return selfLayout
    }

    private func prepareCaptures() {
        for variable in capturedVariables(of: function) {
            if variable.isBoxed {
                locals[ObjectIdentifier(variable)] = .boxed(allocate(.refSlot).ref)
            } else {
                bind(variable, to: allocate(module.layouts.layout(of: variable.type)))
            }
        }
        if let selfReference = function.selfReference {
            let slot = allocate(.refSlot)
            selfClosureSlot = slot.ref
            bind(selfReference, to: slot)
        }
    }

    func capturedVariables(of target: FunctionDecl) -> [Variable] {
        target.captures.filter { $0.localFunction?.isStaticallyCallable != true && $0 !== target.selfReference }
    }

    private func prepareInitializerSelf() {
        guard let selfVariable = function.selfVariable, case .structure(let structure) = module.resolved.resolved(selfVariable.type) else {
            return
        }
        let slots = allocate(module.layouts.layout(of: selfVariable.type))
        bind(selfVariable, to: slots)
        guard !function.delegatesInitialization else { return }
        for (index, field) in structure.fields.enumerated() {
            if let value = field.defaultValue {
                emit(value, into: slots.advanced(by: module.layouts.fieldOffset(structure, index)))
            }
        }
    }

    private func emitImplicitReturn() {
        emitInitializerResult()
        append(Instruction(.ret, a: UInt16(truncatingIfNeeded: keepRefsOnReturn)))
    }

    func emitInitializerResult() {
        guard isInitializer, let selfVariable = function.selfVariable, case .slots(let slots)? = locals[ObjectIdentifier(selfVariable)] else { return }
        let selfLayout = module.layouts.layout(of: selfVariable.type)
        guard case .structure(let owner) = module.resolved.resolved(function.result), owner.isClass else {
            moveSlots(from: slots, to: resultSlots, layout: selfLayout, consuming: false)
            return
        }
        withTemporaries {
            let window = allocate(Layout(raw: 2 + selfLayout.raw, ref: selfLayout.ref))
            moveSlots(from: slots, to: window.advanced(by: Layout(raw: 2, ref: 0)), layout: selfLayout, consuming: false)
            emitObject(from: window, layout: selfLayout, into: resultSlots)
        }
    }

    func bind(_ variable: Variable, to slots: Slots) {
        locals[ObjectIdentifier(variable)] = .slots(slots)
    }

    func allocate(_ layout: Layout) -> Slots {
        let slots = Slots(raw: rawTop, ref: refTop)
        rawTop += layout.raw
        refTop += layout.ref
        rawPeak = max(rawPeak, rawTop)
        refPeak = max(refPeak, refTop)
        if rawTop > Int(UInt16.max) || refTop > Int(UInt16.max) {
            hasOverflowed = true
        }
        return slots
    }

    func register(_ value: Int) -> UInt16 {
        if value > Int(UInt16.max) || value < 0 {
            hasOverflowed = true
        }
        return UInt16(truncatingIfNeeded: value)
    }

    @discardableResult
    func append(_ instruction: Instruction) -> Int {
        code.append(instruction)
        positions.append(currentPosition)
        return code.count - 1
    }

    func emitOp(_ op: Opcode, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0) {
        append(Instruction(op, a: register(a), b: register(b), c: register(c)))
    }

    func emitWide(_ op: Opcode, _ a: Int, _ value: Int) {
        append(Instruction(op, a: register(a), wide: Int32(truncatingIfNeeded: value)))
    }

    func emitJump(_ op: Opcode, _ condition: Int = 0) -> Int {
        append(Instruction(op, a: register(condition), wide: 0))
    }

    func patch(_ index: Int) {
        let distance = code.count - index - 1
        guard code[index].op == .jumpIfGreaterEqualInt else {
            code[index].wide = Int32(distance)
            return
        }
        if let short = Int16(exactly: distance) {
            code[index].c = UInt16(bitPattern: short)
        } else {
            hasFarOrderedBranch = true
        }
    }

    func emitJumpIfNotLess(_ left: Int, _ right: Int) -> Int {
        append(Instruction(.jumpIfGreaterEqualInt, a: register(left), b: register(right)))
    }

    func emitJumpBack(_ op: Opcode, to target: Int, _ condition: Int = 0) {
        let index = code.count
        append(Instruction(op, a: register(condition), wide: Int32(target - index - 1)))
    }

    func moveSlots(from source: Slots, to target: Slots, layout: Layout, consuming: Bool) {
        guard source != target else { return }
        switch layout.raw {
        case 0: break
        case 1: emitOp(.moveRaw, target.raw, source.raw)
        default: emitOp(.moveRawRange, target.raw, source.raw, layout.raw)
        }
        switch (layout.ref, consuming) {
        case (0, _): break
        case (1, true): emitOp(.takeRef, target.ref, source.ref)
        case (1, false): emitOp(.moveRef, target.ref, source.ref)
        case (_, true): emitOp(.takeRefRange, target.ref, source.ref, layout.ref)
        case (_, false): emitOp(.moveRefRange, target.ref, source.ref, layout.ref)
        }
    }

    func withTemporaries<T>(_ body: () -> T) -> T {
        let rawMark = rawTop
        let refMark = refTop
        let result = body()
        release(rawMark: rawMark, refMark: refMark)
        return result
    }

    func release(rawMark: Int, refMark: Int) {
        if refPeakSince(refMark) > 0 {
            emitOp(.clearRefRange, refMark, refTop - refMark)
        }
        rawTop = rawMark
        refTop = refMark
    }

    private func refPeakSince(_ mark: Int) -> Int {
        refTop - mark
    }

    func emitBlock(_ statements: [Stmt]) {
        let rawMark = rawTop
        let refMark = refTop
        for statement in statements {
            emit(statement)
        }
        release(rawMark: rawMark, refMark: refMark)
    }
}
