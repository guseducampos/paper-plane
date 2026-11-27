import EngineBytecode
import EngineVM

private let presentationViewAPI = -31

extension ViewNode {
    var presentedItems: [String: Int] {
        var items: [String: Int] = [:]
        collectPresentedItems(into: &items)
        return items
    }

    private func collectPresentedItems(into items: inout [String: Int]) {
        if api == presentationViewAPI, bool(1) == true {
            items["presented \(int(3).map(String.init) ?? string(4) ?? "")", default: 0] += 1
        }
        if api == navigationScreenViewAPI {
            items["screen \(int(0) ?? -1)", default: 0] += 1
        }
        for argument in arguments {
            switch argument {
            case .view(let child)?: child.collectPresentedItems(into: &items)
            case .views(let children)?: children.forEach { $0.collectPresentedItems(into: &items) }
            default: continue
            }
        }
    }
}

func presentsDifferentlyWithinTheAction(before: ViewNode?, steps: [PublishStep], final: ViewNode) -> Bool {
    guard !steps.isEmpty else { return false }
    let finalItems = final.presentedItems
    let kept = (before?.presentedItems ?? [:]).filter { finalItems[$0.key] != nil }
    return steps.contains { step in
        let items = step.node.presentedItems
        let presentsMore = items.contains { (finalItems[$0.key] ?? 0) < $0.value }
        let dropsAKeptOne = kept.contains { (items[$0.key] ?? 0) < min($0.value, finalItems[$0.key] ?? 0) }
        return presentsMore || dropsAKeptOne
    }
}
