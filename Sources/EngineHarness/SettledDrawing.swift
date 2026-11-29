import Engine
import EngineBytecode
import EngineSwiftUI
import EngineVM

public let maximumSettlingDraws = maximumCostlyContainerNesting + 4

public struct SettledDrawing<Drawn> {
    public let drawn: Drawn
    public let isSettled: Bool
    public var layoutStop: TrapReason?
}

public typealias LayoutStop = @MainActor (TrapReason) -> Void

@MainActor
public func drawSettled<Drawn>(
    _ session: ProgramSession,
    _ draw: (ViewNode, @escaping @MainActor (Int, ViewArgument) -> Void, @escaping LayoutStop) -> Drawn
) -> SettledDrawing<Drawn>? {
    guard case .rendered(var node) = session.outcome else { return nil }
    session.lazyRowTurnLimits = .unlimited
    let stops = LayoutStops()
    let stop: LayoutStop = { stops.first = stops.first ?? $0 }
    for _ in 0..<maximumSettlingDraws {
        var reported: [Int: ViewArgument] = [:]
        let drawn = draw(node, { binding, value in reported[binding] = value }, stop)
        session.finishShapePass()
        session.finishLazyRowTurn()
        guard !reported.isEmpty else { return SettledDrawing(drawn: drawn, isSettled: true, layoutStop: stops.first) }
        for (binding, value) in reported.sorted(by: { $0.key < $1.key }) {
            session.write(binding: binding, value)
        }
        guard case .rendered(let next) = session.outcome else { return SettledDrawing(drawn: drawn, isSettled: false, layoutStop: stops.first) }
        node = next
    }
    let drawn = draw(node, { _, _ in }, stop)
    return SettledDrawing(drawn: drawn, isSettled: false, layoutStop: stops.first)
}

@MainActor
private final class LayoutStops {
    var first: TrapReason?
}
