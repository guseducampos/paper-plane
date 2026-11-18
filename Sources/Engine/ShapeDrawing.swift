import CoreGraphics
import EngineBytecode
import EngineVM

private let maximumCachedShapePaths = 1024

struct ShapePathKey: Hashable {
    let action: Int
    let fingerprint: Int
    let rect: ShapeRect
}

final class ShapePathCache {
    var paths: [ShapePathKey: [Double]] = [:]
    var failure: RuntimeTrap?
    var evaluations = 0
}

extension ProgramSession {
    public var shapeFailure: RuntimeTrap? {
        shapePaths.failure
    }

    public var shapePathEvaluations: Int {
        shapePaths.evaluations
    }

    public func shapePath(action: Int, fingerprint: Int, in rect: CGRect) -> [Double] {
        shapePath(action: action, fingerprint: fingerprint, in: ShapeRect(x: Double(rect.origin.x), y: Double(rect.origin.y), width: Double(rect.size.width), height: Double(rect.size.height)))
    }

    public func shapePath(action: Int, fingerprint: Int, in rect: ShapeRect) -> [Double] {
        let key = ShapePathKey(action: action, fingerprint: fingerprint, rect: rect)
        if let cached = shapePaths.paths[key] { return cached }
        guard isDrawingShapes else { return [] }
        shapePaths.evaluations += 1
        let drawn: [Double]
        switch machineShapePath(action: action, in: rect) {
        case .drawn(let numbers):
            drawn = numbers
        case .failed(let trap):
            if shapePaths.failure == nil {
                shapePaths.failure = trap.map(runtimeShapeTrap) ?? RuntimeTrap(reason: "a Shape's path(in:) could not run for a rect SwiftUI chose", line: 0)
            }
            drawn = []
        }
        if shapePaths.paths.count >= maximumCachedShapePaths {
            shapePaths.paths.removeAll(keepingCapacity: true)
        }
        shapePaths.paths[key] = drawn
        return drawn
    }
}
