import EngineVM
import SwiftUI

let tagAPI = -28
let implicitTagAPI = -29
let pickerAPI = -30
let selectionListAPI = -34
let noSelectedTag = EngineTag(action: Int.min)

struct EngineTag: Hashable {
    let action: Int
}

private let selectionContainerAPIs: Set<Int> = [pickerAPI, selectionListAPI, tabViewAPI]

extension ViewNode {
    var isActiveTag: Bool {
        bool(1) == true
    }

    var isSelectedTag: Bool {
        bool(2) == true
    }

    var hasActiveExplicitTag: Bool {
        var current = self
        while true {
            if current.api == tagAPI, current.isActiveTag { return true }
            guard case .view(let receiver)? = current.argumentValue(0) else { return false }
            current = receiver
        }
    }
}

func selectedTagOnTheChain(of node: ViewNode) -> EngineTag? {
    var current = node
    while true {
        if current.api == tagAPI, current.isActiveTag {
            return current.isSelectedTag ? EngineTag(action: current.action(3)) : nil
        }
        guard case .view(let receiver)? = current.argumentValue(0) else { return nil }
        current = receiver
    }
}

private let rowsAPI = -4
private let branchesAPI = -3

func selectedTagAmongElements(_ nodes: [ViewNode]) -> (tag: EngineTag, element: ViewNode)? {
    for node in nodes {
        switch node.api {
        case rowsAPI:
            for row in node.views(0) {
                if let found = selectedTagAmongElements(row.views(1)) { return found }
            }
        case branchesAPI:
            if let found = selectedTagAmongElements(node.views(1)) { return found }
        case implicitTagAPI:
            for element in node.views(0) {
                if let explicit = selectedTagOnTheChain(of: element) { return (explicit, element) }
                if node.isActiveTag, node.isSelectedTag, !element.hasActiveExplicitTag { return (EngineTag(action: node.action(3)), element) }
            }
        default:
            if let explicit = selectedTagOnTheChain(of: node) { return (explicit, node) }
        }
    }
    return nil
}

func selectedTag(in nodes: [ViewNode]) -> EngineTag? {
    for node in nodes {
        if let found = selectedTag(below: node) { return found }
    }
    return nil
}

private func selectedTag(below node: ViewNode) -> EngineTag? {
    if selectionContainerAPIs.contains(node.api) { return nil }
    if node.api == tagAPI, node.isActiveTag, node.isSelectedTag {
        return EngineTag(action: node.action(3))
    }
    if node.api == implicitTagAPI {
        for element in node.views(0) {
            if node.isActiveTag, node.isSelectedTag, !element.hasActiveExplicitTag { return EngineTag(action: node.action(3)) }
            if let found = selectedTag(below: element) { return found }
        }
        return nil
    }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?:
            if let found = selectedTag(below: child) { return found }
        case .views(let children)?:
            if let found = selectedTag(in: children) { return found }
        default:
            continue
        }
    }
    return nil
}

struct TaggedView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.isActiveTag {
            renderView(node.view(0), tokens).tag(EngineTag(action: node.action(3)), includeOptional: false)
        } else {
            renderView(node.view(0), tokens)
        }
    }
}

struct ImplicitlyTaggedViews: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let elements = node.views(0)
        let tag = EngineTag(action: node.action(3))
        let isActive = node.isActiveTag
        ForEach(elements.indices, id: \.self) { index in
            if isActive, !elements[index].hasActiveExplicitTag {
                NodeView(node: elements[index], tokens: tokens).tag(tag, includeOptional: false)
            } else {
                NodeView(node: elements[index], tokens: tokens)
            }
        }
    }
}

struct PickerContainer: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let selected = selectedTag(in: node.views(1)) ?? noSelectedTag
        let perform = tokens.perform
        let selection = Binding<EngineTag>(get: { selected }, set: { tag in MainActor.assumeIsolated { perform(tag.action) } })
        let picker = Picker(selection: selection) {
            ChildViews(nodes: node.views(1), tokens: tokens)
        } label: {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
        tokens.decorate(AnyView(picker), ControlIdentity(isAction: false, id: node.int(2) ?? 0))
    }
}

struct SelectionListContainer: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let selected = selectedTag(in: node.views(0))
        let perform = tokens.perform
        let clear = node.action(1)
        let selection = Binding<EngineTag?>(get: { selected }, set: { tag in MainActor.assumeIsolated { perform(tag?.action ?? clear) } })
        let list = List(selection: selection) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
        tokens.decorate(AnyView(list), ControlIdentity(isAction: false, id: node.int(2) ?? 0))
    }
}
