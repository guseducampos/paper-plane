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

final class ShapePathCache: @unchecked Sendable {
    private var entries: [ShapePathKey: CachedShapePath] = [:]
    private var useClock = 0
    private(set) var cachedNumbers = 0
    var failure: RuntimeTrap?
    var evaluations = 0
    var passSteps = 0
    var passNumbers = 0
    private var isPassOpen = false

    var count: Int { entries.count }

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
}
