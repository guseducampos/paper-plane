import EngineBytecode
import EngineVM
import SwiftUI

func safeGridItems(_ items: [GridItem]) -> [GridItem] {
    items.map { item in
        guard case .adaptive(let minimum, let maximum) = item.size else { return item }
        let safeMinimum = minimum.isFinite ? max(minimum, smallestAdaptiveGridMinimum) : smallestAdaptiveGridMinimum
        let safeMaximum = maximum >= safeMinimum ? maximum : safeMinimum
        let safeSpacing = item.spacing.map { $0.isFinite && safeMinimum + $0 > 0 ? $0 : 0 }
        return GridItem(.adaptive(minimum: safeMinimum, maximum: safeMaximum), spacing: safeSpacing, alignment: item.alignment)
    }
}

func narrowestAdaptiveTrack(_ items: [GridItem]) -> CGFloat? {
    items.compactMap { item -> CGFloat? in
        guard case .adaptive(let minimum, _) = item.size else { return nil }
        return minimum + (item.spacing ?? 0)
    }.min()
}

@MainActor @inline(never)
func boundedAdaptiveGrid(_ node: ViewNode, _ tokens: RenderContext, along axis: Axis, _ grid: AnyView) -> AnyView {
    let items = safeGridItems(node.values(0, tokens, valueArgument_GridItem) ?? [])
    guard let narrowest = narrowestAdaptiveTrack(items) else { return grid }
    let stop = tokens.stopForLayout
    let bound = AdaptiveGridBound(axis: axis, limit: narrowest * CGFloat(maximumAdaptiveGridTracks), reportsAtOnce: tokens.recordsLayoutStops) {
        stop?(.adaptiveGridTooLarge)
    }
    return AnyView(bound { grid })
}

struct AdaptiveGridBound: Layout {
    let axis: Axis
    let limit: CGFloat
    let reportsAtOnce: Bool
    let exceeded: @MainActor @Sendable () -> Void

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(bounded(proposal)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: bounded(proposal))
    }

    private func bounded(_ proposal: ProposedViewSize) -> ProposedViewSize {
        switch axis {
        case .horizontal:
            guard let width = proposal.width, width > limit else { return proposal }
            reportExceeded()
            return ProposedViewSize(width: limit, height: proposal.height)
        case .vertical:
            guard let height = proposal.height, height > limit else { return proposal }
            reportExceeded()
            return ProposedViewSize(width: proposal.width, height: limit)
        }
    }

    private func reportExceeded() {
        let exceeded = exceeded
        if reportsAtOnce, Thread.isMainThread {
            MainActor.assumeIsolated { exceeded() }
            return
        }
        DispatchQueue.main.async { exceeded() }
    }
}
