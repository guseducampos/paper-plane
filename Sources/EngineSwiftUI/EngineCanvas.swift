import EngineBytecode
import EngineVM
import SwiftUI

let canvasAPI = canvasViewAPI

private let maximumCachedCanvasDrawings = 1024
private let maximumCachedCanvasNumbers = 4 * maximumDrawnPathNumbers

private struct DrawnCanvasKey: Hashable {
    let action: Int
    let fingerprint: Int
    let width: CGFloat
    let height: CGFloat

    init?(action: Int, fingerprint: Int, size: CGSize) {
        guard size.width.isFinite, size.height.isFinite else { return nil }
        self.action = action
        self.fingerprint = fingerprint
        width = size.width
        height = size.height
    }
}

private struct CachedDrawnCanvas {
    let drawing: CanvasDrawing
    var lastUse: Int
}

final class CanvasDrawer: @unchecked Sendable {
    let draw: @MainActor (Int, Int, CGSize) -> CanvasDrawing
    private var entries: [DrawnCanvasKey: CachedDrawnCanvas] = [:]
    private var useClock = 0
    private var cachedNumbers = 0

    init(_ draw: @escaping @MainActor (Int, Int, CGSize) -> CanvasDrawing) {
        self.draw = draw
    }

    func drawing(action: Int, fingerprint: Int, size: CGSize) -> CanvasDrawing {
        guard Thread.isMainThread else { return CanvasDrawing() }
        return MainActor.assumeIsolated {
            cachedDrawing(action: action, fingerprint: fingerprint, size: size)
        }
    }

    @MainActor
    private func cachedDrawing(action: Int, fingerprint: Int, size: CGSize) -> CanvasDrawing {
        guard let key = DrawnCanvasKey(action: action, fingerprint: fingerprint, size: size) else {
            return draw(action, fingerprint, size)
        }
        if var entry = entries[key] {
            useClock &+= 1
            entry.lastUse = useClock
            entries[key] = entry
            return entry.drawing
        }
        let built = draw(action, fingerprint, size)
        store(built, for: key)
        return built
    }

    @MainActor
    private func store(_ drawing: CanvasDrawing, for key: DrawnCanvasKey) {
        useClock &+= 1
        if let previous = entries[key] {
            cachedNumbers -= previous.drawing.commands.count
        }
        entries[key] = CachedDrawnCanvas(drawing: drawing, lastUse: useClock)
        cachedNumbers += drawing.commands.count
        if entries.count > maximumCachedCanvasDrawings || cachedNumbers > maximumCachedCanvasNumbers {
            evictLeastRecentlyUsedHalf()
        }
    }

    @MainActor
    private func evictLeastRecentlyUsedHalf() {
        let byAge = entries.sorted { $0.value.lastUse < $1.value.lastUse }
        var index = 0
        while index < byAge.count, entries.count > maximumCachedCanvasDrawings / 2 || cachedNumbers > maximumCachedCanvasNumbers / 2 {
            let (key, entry) = byAge[index]
            entries[key] = nil
            cachedNumbers -= entry.drawing.commands.count
            index += 1
        }
    }
}

private struct CanvasCommandReader {
    let numbers: [Double]
    var position = 0

    var hasMore: Bool { position < numbers.count }

    mutating func next() -> Double {
        guard position < numbers.count else { return 0 }
        defer { position += 1 }
        return numbers[position]
    }

    mutating func nextInt() -> Int {
        Int(next())
    }

    mutating func slice(count: Int) -> [Double] {
        guard count > 0 else { return [] }
        guard position + count <= numbers.count else {
            position = numbers.count
            return []
        }
        let out = Array(numbers[position..<(position + count)])
        position += count
        return out
    }
}

private func applyCanvasTransforms(_ transforms: [Double], to context: inout GraphicsContext) {
    var reader = CanvasCommandReader(numbers: transforms)
    while reader.hasMore {
        switch reader.nextInt() {
        case 1:
            let x = CGFloat(reader.next())
            let y = CGFloat(reader.next())
            context.translateBy(x: x, y: y)
        case 2:
            let x = CGFloat(reader.next())
            let y = CGFloat(reader.next())
            context.scaleBy(x: x, y: y)
        case 3:
            let radians = reader.next()
            context.rotate(by: .radians(radians))
        case 4:
            let count = reader.nextInt()
            let pathNumbers = reader.slice(count: count)
            context.clip(to: replayedPath(pathNumbers))
        default:
            return
        }
    }
}

@MainActor
private func replayCanvasDrawing(_ drawing: CanvasDrawing, into rootContext: inout GraphicsContext, tokens: RenderContext) {
    var reader = CanvasCommandReader(numbers: drawing.commands)
    while reader.hasMore {
        let op = reader.nextInt()
        let opacity = reader.next()
        let transformCount = reader.nextInt()
        let transforms = reader.slice(count: transformCount)
        let emit: (inout GraphicsContext) -> Void
        switch op {
        case 1:
            let colorIndex = reader.nextInt()
            let eoFill = reader.next() != 0
            let antialiased = reader.next() != 0
            let pathCount = reader.nextInt()
            let pathNumbers = reader.slice(count: pathCount)
            guard drawing.nodes.indices.contains(colorIndex) else { continue }
            let color = valueArgument_Color(.view(drawing.nodes[colorIndex]), tokens) ?? .primary
            let path = replayedPath(pathNumbers)
            let style = FillStyle(eoFill: eoFill, antialiased: antialiased)
            emit = { ctx in ctx.fill(path, with: .color(color), style: style) }
        case 2:
            let colorIndex = reader.nextInt()
            let lineWidth = CGFloat(reader.next())
            let pathCount = reader.nextInt()
            let pathNumbers = reader.slice(count: pathCount)
            guard drawing.nodes.indices.contains(colorIndex) else { continue }
            let color = valueArgument_Color(.view(drawing.nodes[colorIndex]), tokens) ?? .primary
            let path = replayedPath(pathNumbers)
            emit = { ctx in ctx.stroke(path, with: .color(color), lineWidth: lineWidth) }
        case 3:
            let colorIndex = reader.nextInt()
            let styleIndex = reader.nextInt()
            let pathCount = reader.nextInt()
            let pathNumbers = reader.slice(count: pathCount)
            guard drawing.nodes.indices.contains(colorIndex), drawing.nodes.indices.contains(styleIndex) else { continue }
            let color = valueArgument_Color(.view(drawing.nodes[colorIndex]), tokens) ?? .primary
            let style = strokeStyle(drawing.nodes[styleIndex])
            let path = replayedPath(pathNumbers)
            emit = { ctx in ctx.stroke(path, with: .color(color), style: style) }
        case 4:
            let textIndex = reader.nextInt()
            let x = CGFloat(reader.next())
            let y = CGFloat(reader.next())
            let anchorX = CGFloat(reader.next())
            let anchorY = CGFloat(reader.next())
            guard drawing.nodes.indices.contains(textIndex) else { continue }
            let text = renderText(drawing.nodes[textIndex], tokens)
            let point = CGPoint(x: x, y: y)
            let anchor = UnitPoint(x: anchorX, y: anchorY)
            emit = { ctx in ctx.draw(text, at: point, anchor: anchor) }
        default:
            return
        }
        if transforms.isEmpty && opacity == 1.0 {
            emit(&rootContext)
        } else {
            rootContext.drawLayer { local in
                applyCanvasTransforms(transforms, to: &local)
                local.opacity = opacity
                emit(&local)
            }
        }
    }
}

struct EngineCanvasView: View {
    let action: Int
    let fingerprint: Int
    let opaque: Bool
    let tokens: RenderContext

    var body: some View {
        Canvas(opaque: opaque) { context, size in
            guard let drawer = tokens.drawCanvas else { return }
            let drawing = drawer.drawing(action: action, fingerprint: fingerprint, size: size)
            guard !drawing.isEmpty else { return }
            replayCanvasDrawing(drawing, into: &context, tokens: tokens)
        }
    }
}

@MainActor
func engineCanvas(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(
        EngineCanvasView(
            action: node.action(0),
            fingerprint: node.int(1) ?? 0,
            opaque: node.bool(2) ?? false,
            tokens: tokens
        )
    )
}
