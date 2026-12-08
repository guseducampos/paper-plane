import EngineBytecode
import EngineVM
import SwiftUI

let pathAPI = -60

private struct PathReader {
    let numbers: [Double]
    var position = 0

    mutating func next() -> CGFloat {
        guard position < numbers.count else { return 0 }
        defer { position += 1 }
        return CGFloat(numbers[position])
    }

    mutating func point() -> CGPoint {
        let x = next()
        return CGPoint(x: x, y: next())
    }

    mutating func size() -> CGSize {
        let width = next()
        return CGSize(width: width, height: next())
    }

    mutating func rect() -> CGRect {
        let origin = point()
        return CGRect(origin: origin, size: size())
    }

    mutating func angle() -> Angle {
        let isRadians = next() != 0
        let value = Double(next())
        return isRadians ? .radians(value) : .degrees(value)
    }

    var hasMore: Bool { position < numbers.count }
}

@MainActor
func enginePath(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    replayedPath(node.numbers(0))
}

func replayedPath(_ numbers: [Double]) -> Path {
    var reader = PathReader(numbers: numbers)
    var path = Path()
    while reader.hasMore {
        let command = Int(reader.next())
        switch command {
        case 0: path.move(to: reader.point())
        case 1: path.addLine(to: reader.point())
        case 2:
            let end = reader.point()
            path.addQuadCurve(to: end, control: reader.point())
        case 3:
            let end = reader.point()
            let first = reader.point()
            path.addCurve(to: end, control1: first, control2: reader.point())
        case 4:
            let center = reader.point()
            let radius = reader.next()
            let start = reader.angle()
            let end = reader.angle()
            path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: reader.next() != 0)
        case 5: path.addRect(reader.rect())
        case 6:
            let rect = reader.rect()
            path.addRoundedRect(in: rect, cornerSize: reader.size())
        case 7: path.addEllipse(in: reader.rect())
        case 8: path.closeSubpath()
        case 9: path = Path(reader.rect())
        case 10:
            let rect = reader.rect()
            path = Path(roundedRect: rect, cornerRadius: reader.next())
        case 11:
            let rect = reader.rect()
            path = Path(roundedRect: rect, cornerSize: reader.size())
        case 12: path = Path(ellipseIn: reader.rect())
        case 13:
            let count = Int(reader.next())
            path.addLines((0..<max(count, 0)).map { _ in reader.point() })
        default:
            return path
        }
    }
    return path
}

let shapeTransformAPI = -61
let strokeStyleAPI = -62
let styledStrokeAPI = -63
let chartLineStyleAPI = -65

private let lineCaps: [CGLineCap] = [.butt, .round, .square]
private let lineJoins: [CGLineJoin] = [.miter, .round, .bevel]

@MainActor
func engineTransformedShape(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    let base = shapeArgument(node.view(0), tokens)
    let first = node.cgFloat(2) ?? 0
    let second = node.cgFloat(3) ?? 0
    switch node.int(1) {
    case 0: return AnyShape(base.trim(from: first, to: second))
    case 1: return AnyShape(base.stroke(style: strokeStyle(node.view(4))))
    default: return AnyShape(base.stroke(lineWidth: first))
    }
}

func strokeStyle(_ node: ViewNode) -> StrokeStyle {
    let cap = node.int(1).flatMap { lineCaps.indices.contains($0) ? lineCaps[$0] : nil } ?? .butt
    let join = node.int(2).flatMap { lineJoins.indices.contains($0) ? lineJoins[$0] : nil } ?? .miter
    return StrokeStyle(
        lineWidth: node.cgFloat(0) ?? 1,
        lineCap: cap,
        lineJoin: join,
        miterLimit: node.cgFloat(3) ?? 10,
        dash: node.numbers(4).map { CGFloat($0) },
        dashPhase: node.cgFloat(5) ?? 0
    )
}

@MainActor
func styledStroke(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let content = valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)
    return AnyView(shapeArgument(node.view(0), tokens).stroke(content, style: strokeStyle(node.view(2)), antialiased: node.bool(3) ?? true))
}

let customShapeAPI = -64

private let maximumCachedDrawnPaths = 1024
private let maximumCachedDrawnPathNumbers = 4 * maximumDrawnPathNumbers

private struct DrawnShapeKey: Hashable {
    let action: Int
    let fingerprint: Int
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat

    init?(action: Int, fingerprint: Int, rect: CGRect) {
        guard rect.origin.x.isFinite, rect.origin.y.isFinite, rect.size.width.isFinite, rect.size.height.isFinite else {
            return nil
        }
        self.action = action
        self.fingerprint = fingerprint
        x = rect.origin.x
        y = rect.origin.y
        width = rect.size.width
        height = rect.size.height
    }
}

private struct CachedDrawnPath {
    let path: Path
    let numberCount: Int
    var lastUse: Int
}

final class ShapeDrawer: @unchecked Sendable {
    let draw: @MainActor (Int, Int, CGRect) -> [Double]
    private var entries: [DrawnShapeKey: CachedDrawnPath] = [:]
    private var useClock = 0
    private var cachedNumbers = 0

    init(_ draw: @escaping @MainActor (Int, Int, CGRect) -> [Double]) {
        self.draw = draw
    }

    func path(action: Int, fingerprint: Int, in rect: CGRect) -> Path {
        guard Thread.isMainThread else { return Path() }
        return MainActor.assumeIsolated {
            cachedPath(action: action, fingerprint: fingerprint, in: rect)
        }
    }

    @MainActor
    private func cachedPath(action: Int, fingerprint: Int, in rect: CGRect) -> Path {
        guard let key = DrawnShapeKey(action: action, fingerprint: fingerprint, rect: rect) else {
            return replayedPath(draw(action, fingerprint, rect))
        }
        if var entry = entries[key] {
            useClock &+= 1
            entry.lastUse = useClock
            entries[key] = entry
            return entry.path
        }
        let numbers = draw(action, fingerprint, rect)
        guard !numbers.isEmpty else { return Path() }
        let built = replayedPath(numbers)
        store(built, numberCount: numbers.count, for: key)
        return built
    }

    @MainActor
    private func store(_ path: Path, numberCount: Int, for key: DrawnShapeKey) {
        useClock &+= 1
        if let previous = entries[key] {
            cachedNumbers -= previous.numberCount
        }
        entries[key] = CachedDrawnPath(path: path, numberCount: numberCount, lastUse: useClock)
        cachedNumbers += numberCount
        if entries.count > maximumCachedDrawnPaths || cachedNumbers > maximumCachedDrawnPathNumbers {
            evictLeastRecentlyUsedHalf()
        }
    }

    @MainActor
    private func evictLeastRecentlyUsedHalf() {
        let byAge = entries.sorted { $0.value.lastUse < $1.value.lastUse }
        var index = 0
        while index < byAge.count, entries.count > maximumCachedDrawnPaths / 2 || cachedNumbers > maximumCachedDrawnPathNumbers / 2 {
            let (key, entry) = byAge[index]
            entries[key] = nil
            cachedNumbers -= entry.numberCount
            index += 1
        }
    }
}

struct EngineShape: Shape {
    let action: Int
    let fingerprint: Int
    let drawer: ShapeDrawer?

    func path(in rect: CGRect) -> Path {
        drawer?.path(action: action, fingerprint: fingerprint, in: rect) ?? Path()
    }
}

@MainActor
func engineCustomShape(_ node: ViewNode, _ tokens: RenderContext) -> EngineShape {
    EngineShape(action: node.action(0), fingerprint: node.int(1) ?? 0, drawer: tokens.drawShape)
}
