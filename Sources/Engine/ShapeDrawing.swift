import CoreGraphics
import EngineBytecode
import EngineVM
import Foundation

let maximumCachedShapeNumbers = 4 * maximumDrawnPathNumbers
let maximumCachedShapePaths = 4096

struct ShapePathKey: Hashable {
    let action: Int
    let fingerprint: Int
    let rect: ShapeRect
}

private struct CachedShapePath {
    let numbers: [Double]
    var lastUse: Int
}

struct CanvasDrawKey: Hashable {
    let action: Int
    let fingerprint: Int
    let width: Double
    let height: Double
}

private struct CachedCanvasDrawing {
    let drawing: CanvasDrawing
    var lastUse: Int
}

final class ShapePathCache: @unchecked Sendable {
    private var entries: [ShapePathKey: CachedShapePath] = [:]
    private var canvasEntries: [CanvasDrawKey: CachedCanvasDrawing] = [:]
    private var useClock = 0
    private(set) var cachedNumbers = 0
    private(set) var cachedCanvasNumbers = 0
    var failure: RuntimeTrap?
    var evaluations = 0
    var passSteps = 0
    var passNumbers = 0
    private var isPassOpen = false

    var count: Int { entries.count }

    func canvasDrawing(for key: CanvasDrawKey) -> CanvasDrawing? {
        guard var entry = canvasEntries[key] else { return nil }
        useClock += 1
        entry.lastUse = useClock
        canvasEntries[key] = entry
        return entry.drawing
    }

    func storeCanvas(_ drawing: CanvasDrawing, for key: CanvasDrawKey) {
        useClock += 1
        if let previous = canvasEntries[key] {
            cachedCanvasNumbers -= previous.drawing.commands.count
        }
        canvasEntries[key] = CachedCanvasDrawing(drawing: drawing, lastUse: useClock)
        cachedCanvasNumbers += drawing.commands.count
        if cachedCanvasNumbers > maximumCachedShapeNumbers || canvasEntries.count > maximumCachedShapePaths {
            evictLeastRecentlyUsedHalfCanvas()
        }
    }

    private func evictLeastRecentlyUsedHalfCanvas() {
        let byAge = canvasEntries.sorted { $0.value.lastUse < $1.value.lastUse }
        var index = 0
        while index < byAge.count, cachedCanvasNumbers > maximumCachedShapeNumbers / 2 || canvasEntries.count > maximumCachedShapePaths / 2 {
            let (key, entry) = byAge[index]
            canvasEntries[key] = nil
            cachedCanvasNumbers -= entry.drawing.commands.count
            index += 1
        }
    }

    func numbers(for key: ShapePathKey) -> [Double]? {
        guard var entry = entries[key] else { return nil }
        useClock += 1
        entry.lastUse = useClock
        entries[key] = entry
        return entry.numbers
    }

    func store(_ numbers: [Double], for key: ShapePathKey) {
        useClock += 1
        entries[key] = CachedShapePath(numbers: numbers, lastUse: useClock)
        cachedNumbers += numbers.count
        if cachedNumbers > maximumCachedShapeNumbers || entries.count > maximumCachedShapePaths {
            evictLeastRecentlyUsedHalf()
        }
    }

    private func evictLeastRecentlyUsedHalf() {
        let byAge = entries.sorted { $0.value.lastUse < $1.value.lastUse }
        var index = 0
        while index < byAge.count, cachedNumbers > maximumCachedShapeNumbers / 2 || entries.count > maximumCachedShapePaths / 2 {
            let (key, entry) = byAge[index]
            entries[key] = nil
            cachedNumbers -= entry.numbers.count
            index += 1
        }
    }

    func openPassIfNeeded() {
        guard !isPassOpen, Thread.isMainThread else { return }
        isPassOpen = true
        DispatchQueue.main.async { [weak self] in
            self?.closePass()
        }
    }

    func closePass() {
        isPassOpen = false
        passSteps = 0
        passNumbers = 0
    }
}

extension ProgramSession {
    public var shapeFailure: RuntimeTrap? {
        shapePaths.failure
    }

    public var shapePathEvaluations: Int {
        shapePaths.evaluations
    }

    public func finishShapePass() {
        shapePaths.closePass()
    }

    var cachedShapeNumbers: Int {
        shapePaths.cachedNumbers
    }

    var cachedShapePathCount: Int {
        shapePaths.count
    }

    public func shapePath(action: Int, fingerprint: Int, in rect: CGRect) -> [Double] {
        shapePath(action: action, fingerprint: fingerprint, in: ShapeRect(x: Double(rect.origin.x), y: Double(rect.origin.y), width: Double(rect.size.width), height: Double(rect.size.height)))
    }

    public func shapePath(action: Int, fingerprint: Int, in rect: ShapeRect) -> [Double] {
        let key = ShapePathKey(action: action, fingerprint: fingerprint, rect: rect)
        if let cached = shapePaths.numbers(for: key) { return cached }
        guard isDrawingShapes else { return [] }
        shapePaths.openPassIfNeeded()
        let allowance = min(maximumShapeSteps, maximumShapeStepsPerPass - shapePaths.passSteps)
        guard allowance > 0 else {
            stopForShapeFailure(RuntimeTrap(reason: TrapReason.shapesTooSlow.message, line: 0, cause: .shapesTooSlow))
            return []
        }
        shapePaths.evaluations += 1
        let (result, steps) = machineShapePath(action: action, in: rect, allowingSteps: allowance)
        shapePaths.passSteps += steps
        switch result {
        case .drawn(let numbers):
            shapePaths.passNumbers += numbers.count
            guard shapePaths.passNumbers <= maximumDrawnPathNumbers else {
                stopForShapeFailure(RuntimeTrap(reason: TrapReason.pathTooLarge.message, line: 0, cause: .pathTooLarge))
                return []
            }
            shapePaths.store(numbers, for: key)
            return numbers
        case .failed(let trap?) where trap.reason == .stepLimitExceeded && allowance < maximumShapeSteps:
            stopForShapeFailure(RuntimeTrap(reason: TrapReason.shapesTooSlow.message, line: 0, cause: .shapesTooSlow))
            return []
        case .failed(let trap?):
            stopForShapeFailure(runtimeShapeTrap(trap))
            return []
        case .failed(nil):
            return []
        }
    }

    public func canvasDrawing(action: Int, fingerprint: Int, size: CGSize) -> CanvasDrawing {
        let width = Double(size.width)
        let height = Double(size.height)
        guard width.isFinite, height.isFinite, abs(width) <= 1e9, abs(height) <= 1e9 else { return CanvasDrawing() }
        let key = CanvasDrawKey(action: action, fingerprint: fingerprint, width: width, height: height)
        if let cached = shapePaths.canvasDrawing(for: key) { return cached }
        guard isDrawingShapes else { return CanvasDrawing() }
        shapePaths.openPassIfNeeded()
        let allowance = min(maximumShapeSteps, maximumShapeStepsPerPass - shapePaths.passSteps)
        guard allowance > 0 else {
            stopForShapeFailure(RuntimeTrap(reason: TrapReason.shapesTooSlow.message, line: 0, cause: .shapesTooSlow))
            return CanvasDrawing()
        }
        shapePaths.evaluations += 1
        let (result, steps) = machineCanvasDrawing(action: action, width: width, height: height, allowingSteps: allowance)
        shapePaths.passSteps += steps
        switch result {
        case .drawn(let drawing):
            shapePaths.passNumbers += drawing.commands.count
            guard shapePaths.passNumbers <= maximumDrawnPathNumbers else {
                stopForShapeFailure(RuntimeTrap(reason: TrapReason.pathTooLarge.message, line: 0, cause: .pathTooLarge))
                return CanvasDrawing()
            }
            shapePaths.storeCanvas(drawing, for: key)
            return drawing
        case .failed(let trap?) where trap.reason == .stepLimitExceeded && allowance < maximumShapeSteps:
            stopForShapeFailure(RuntimeTrap(reason: TrapReason.shapesTooSlow.message, line: 0, cause: .shapesTooSlow))
            return CanvasDrawing()
        case .failed(let trap?):
            stopForShapeFailure(runtimeShapeTrap(trap))
            return CanvasDrawing()
        case .failed(nil):
            return CanvasDrawing()
        }
    }
}
