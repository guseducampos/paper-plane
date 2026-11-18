import Engine
import EngineBytecode
import EngineSwiftUI
import EngineVM

public let maximumSettlingDraws = maximumCostlyContainerNesting + 4

public struct SettledDrawing<Drawn> {
    public let drawn: Drawn
    public let isSettled: Bool
}

@MainActor
public func drawSettled<Drawn>(
    _ session: ProgramSession,
    _ draw: (ViewNode, @escaping @MainActor (Int, ViewArgument) -> Void) -> Drawn
) -> SettledDrawing<Drawn>? {
    guard case .rendered(var node) = session.outcome else { return nil }
    for _ in 0..<maximumSettlingDraws {
        var reported: [Int: ViewArgument] = [:]
        let drawn = draw(node) { binding, value in reported[binding] = value }
        session.finishShapePass()
        guard !reported.isEmpty else { return SettledDrawing(drawn: drawn, isSettled: true) }
        for (binding, value) in reported.sorted(by: { $0.key < $1.key }) {
            session.write(binding: binding, value)
        }
        guard case .rendered(let next) = session.outcome else { return SettledDrawing(drawn: drawn, isSettled: false) }
        node = next
    }
    let drawn = draw(node) { _, _ in }
    return SettledDrawing(drawn: drawn, isSettled: false)
}
