import EngineBytecode

private let maximumFingerprintObjects = 4096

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

extension Machine {
    @inline(never)
    func customShapeNode(_ arguments: [ViewArgument?], closure: Ref) -> ViewNode {
        var fingerprinted = arguments
        if fingerprinted.count > 1 {
            fingerprinted[1] = .int(fingerprint(of: closure))
        }
        return ViewNode(api: customShapeViewAPI, arguments: fingerprinted)
    }

    private func fingerprint(of root: Ref) -> Int {
        var hasher = Hasher()
        var pending: [Ref] = [root]
        var visited = 0
        while let next = pending.popLast() {
            visited += 1
            guard visited <= maximumFingerprintObjects else {
                hasher.combine(nextFingerprintSalt())
                break
            }
            guard let object = next else {
                hasher.combine(0)
                continue
            }
            hasher.combine(object.pointee.kind.rawValue)
            switch object.pointee.kind {
            case .string:
                hasher.combine(stringValue(next))
            case .array:
                let array = arrayPointer(next)
                let count = array.pointee.count
                hasher.combine(count)
                if let raw = array.pointee.raw {
                    for index in 0..<(count * Int(array.pointee.rawStride)) { hasher.combine(raw[index]) }
                }
                if let refs = array.pointee.refs {
                    for index in 0..<(count * Int(array.pointee.refStride)) { pending.append(refs[index]) }
                }
            case .storage:
                let storage = storagePointer(next)
                hasher.combine(storage.pointee.function)
                for index in 0..<Int(storage.pointee.rawCount) { hasher.combine(storage.pointee.raw[index]) }
                for index in 0..<Int(storage.pointee.refCount) { pending.append(storage.pointee.refs[index]) }
            }
        }
        return hasher.finalize()
    }

    private func nextFingerprintSalt() -> Int {
        fingerprintSalt += 1
        return fingerprintSalt
    }

    public func shapePath(action index: Int, in rect: ShapeRect) -> ShapePathResult {
        guard rect.isDrawable, let invoker = program.shapeInvoker, let closure = recordedClosure(index) else { return .failed(nil) }
        let wasRunning = !finished
        let parked = wasRunning ? saveStack() : nil
        if wasRunning, parked == nil { return .failed(nil) }
        let outerSteps = stepsUsed
        let outerViewPath = currentViewPath
        let outerViewPathStack = viewPathStack
        let outerTransaction = requestedTransaction
        let outerSuspension = suspension
        allowSteps(maximumShapeSteps)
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
        case .paused, .suspended:
            result = .failed(nil)
        }
        finished = true
        if let parked {
            restoreStack(parked)
        }
        stepsUsed = outerSteps
        currentViewPath = outerViewPath
        viewPathStack = outerViewPathStack
        requestedTransaction = outerTransaction
        suspension = outerSuspension
        return result
    }

    private func takePathResult() -> [Double] {
        let segments = takeFirstReference()
        defer { heap.release(segments) }
        guard segments != nil else { return [] }
        let array = arrayPointer(segments)
        guard let raw = array.pointee.raw, array.pointee.rawStride == 1 else { return [] }
        return (0..<array.pointee.count).map { doubleValue(raw[$0]) }
    }
}
