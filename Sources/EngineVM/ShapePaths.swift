import EngineBytecode

public struct ShapeRect: Sendable, Hashable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    var isDrawable: Bool {
        [x, y, width, height].allSatisfy { $0.isFinite && abs($0) <= 1e9 }
    }
}

public enum ShapePathResult: Sendable, Equatable {
    case drawn([Double])
    case failed(MachineTrap?)
}

public struct CanvasDrawing: Sendable, Equatable {
    public let commands: [Double]
    public let nodes: [ViewNode]

    public init(commands: [Double] = [], nodes: [ViewNode] = []) {
        self.commands = commands
        self.nodes = nodes
    }

    public var isEmpty: Bool { commands.isEmpty }
}

public enum CanvasDrawResult: Sendable, Equatable {
    case drawn(CanvasDrawing)
    case failed(MachineTrap?)
}

struct CanvasRecordingState {
    var active = false
    var commands: [Double] = []
    var nodes: [ViewNode] = []
}

extension Machine {
    @inline(never)
    func customShapeNode(_ arguments: [ViewArgument?], closure: Ref, api: Int = customShapeViewAPI) -> ViewNode? {
        var fingerprinted = arguments
        if case .action(let identity)? = arguments.first {
            markShapeClosure(identity)
        }
        guard let fingerprint = fingerprint(of: closure) else {
            setViewTreeProblem(.shapeInputTooLarge)
            return nil
        }
        if fingerprinted.count > 1 {
            fingerprinted[1] = .int(fingerprint)
        }
        return ViewNode(api: api, arguments: fingerprinted)
    }

    private func chargeShapeInput(_ words: Int) -> Bool {
        shapeInputWords += words
        return shapeInputWords <= maximumShapeInputWords
    }

    private func fingerprint(of root: Ref) -> Int? {
        var hasher = Hasher()
        var pending: [Ref] = [root]
        var visited: Set<Int> = []
        while let next = pending.popLast() {
            guard chargeShapeInput(1) else { return nil }
            guard let object = next else {
                hasher.combine(0)
                continue
            }
            guard visited.insert(Int(bitPattern: object)).inserted else {
                hasher.combine(-1)
                continue
            }
            hasher.combine(object.pointee.kind.rawValue)
            switch object.pointee.kind {
            case .string:
                let text = stringValue(next)
                guard chargeShapeInput(text.utf8.count / 8) else { return nil }
                hasher.combine(text)
            case .array:
                let array = arrayPointer(next)
                let count = array.pointee.count
                let rawWords = count * Int(array.pointee.rawStride)
                let refWords = count * Int(array.pointee.refStride)
                guard chargeShapeInput(rawWords + refWords) else { return nil }
                hasher.combine(count)
                if let raw = array.pointee.raw {
                    for index in 0..<rawWords { hasher.combine(raw[index]) }
                }
                if let refs = array.pointee.refs {
                    for index in 0..<refWords { pending.append(refs[index]) }
                }
            case .storage:
                let storage = storagePointer(next)
                let rawCount = Int(storage.pointee.rawCount)
                let refCount = Int(storage.pointee.refCount)
                guard chargeShapeInput(rawCount + refCount) else { return nil }
                hasher.combine(storage.pointee.function)
                let storageRaw = storage.rawSlots
                let storageRefs = storage.refSlots
                for index in 0..<rawCount { hasher.combine(storageRaw[index]) }
                for index in 0..<refCount { pending.append(storageRefs[index]) }
            }
        }
        return hasher.finalize()
    }

    public func shapePath(action index: Int, in rect: ShapeRect) -> ShapePathResult {
        shapePath(action: index, in: rect, allowingSteps: maximumShapeSteps).result
    }

    public func shapePath(action index: Int, in rect: ShapeRect, allowingSteps allowance: Int) -> (result: ShapePathResult, steps: Int) {
        guard rect.isDrawable, let invoker = program.shapeInvoker, let closure = recordedClosure(index, isShape: true) else { return (.failed(nil), 0) }
        let wasRunning = !finished
        let parked = wasRunning ? saveStack() : nil
        let outerSteps = stepsUsed
        let outerViewPath = currentViewPath
        let outerViewPathStack = viewPathStack
        let outerIsBuildingRootView = isBuildingRootView
        let outerTracking = writeTracking
        let outerNotesAreArmed = writeNotesAreArmed
        writeTracking.isTracking = false
        writeNotesAreArmed = false
        let outerSuspension = suspension
        allowSteps(allowance)
        let firstStep = stepsUsed
        beginCall(function: invoker)
        retain(closure)
        replaceFirstReference(with: closure)
        for (offset, value) in [rect.x, rect.y, rect.width, rect.height].enumerated() {
            writeRaw(doubleBits(value), at: offset)
        }
        let status = run()
        let result: ShapePathResult
        switch status {
        case .completed:
            result = .drawn(takePathResult())
        case .trapped(let trap):
            result = .failed(trap)
            releaseStackReferences()
        case .paused, .suspended:
            result = .failed(nil)
            releaseStackReferences()
        }
        finished = true
        let spent = stepsUsed - firstStep
        if let parked {
            restoreStack(parked)
        }
        stepsUsed = outerSteps
        currentViewPath = outerViewPath
        viewPathStack = outerViewPathStack
        isBuildingRootView = outerIsBuildingRootView
        writeTracking = outerTracking
        writeNotesAreArmed = outerNotesAreArmed
        suspension = outerSuspension
        return (result, spent)
    }

    private func takePathResult() -> [Double] {
        let segments = takeFirstReference()
        defer { heap.release(segments) }
        guard segments != nil else { return [] }
        let array = arrayPointer(segments)
        guard let raw = array.pointee.raw, array.pointee.rawStride == 1 else { return [] }
        return (0..<array.pointee.count).map { doubleValue(raw[$0]) }
    }

    public func canvasDrawing(action index: Int, width: Double, height: Double) -> CanvasDrawResult {
        canvasDrawing(action: index, width: width, height: height, allowingSteps: maximumShapeSteps).result
    }

    public func canvasDrawing(action index: Int, width: Double, height: Double, allowingSteps allowance: Int) -> (result: CanvasDrawResult, steps: Int) {
        guard width.isFinite, height.isFinite, abs(width) <= 1e9, abs(height) <= 1e9,
              let invoker = program.canvasInvoker, let closure = recordedClosure(index, isShape: true) else {
            return (.failed(nil), 0)
        }
        let wasRunning = !finished
        let parked = wasRunning ? saveStack() : nil
        let outerSteps = stepsUsed
        let outerViewPath = currentViewPath
        let outerViewPathStack = viewPathStack
        let outerIsBuildingRootView = isBuildingRootView
        let outerTracking = writeTracking
        let outerNotesAreArmed = writeNotesAreArmed
        let outerRecording = canvasRecording
        writeTracking.isTracking = false
        writeNotesAreArmed = false
        let outerSuspension = suspension
        canvasRecording = CanvasRecordingState(active: true, commands: [], nodes: [])
        allowSteps(allowance)
        let firstStep = stepsUsed
        beginCall(function: invoker)
        retain(closure)
        replaceFirstReference(with: closure)
        writeRaw(doubleBits(width), at: 0)
        writeRaw(doubleBits(height), at: 1)
        let status = run()
        let recorded = CanvasDrawing(commands: canvasRecording.commands, nodes: canvasRecording.nodes)
        canvasRecording = outerRecording
        let result: CanvasDrawResult
        switch status {
        case .completed:
            result = .drawn(recorded)
        case .trapped(let trap):
            result = .failed(trap)
            releaseStackReferences()
        case .paused, .suspended:
            result = .failed(nil)
            releaseStackReferences()
        }
        finished = true
        let spent = stepsUsed - firstStep
        if let parked {
            restoreStack(parked)
        }
        stepsUsed = outerSteps
        currentViewPath = outerViewPath
        viewPathStack = outerViewPathStack
        isBuildingRootView = outerIsBuildingRootView
        writeTracking = outerTracking
        writeNotesAreArmed = outerNotesAreArmed
        suspension = outerSuspension
        return (result, spent)
    }
}
