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
    var found: [EngineTag] = []
    collectSelectedTags(in: nodes, into: &found, stopsAtFirst: true)
    return found.first
}

func selectedTags(in nodes: [ViewNode]) -> Set<EngineTag> {
    var found: [EngineTag] = []
    collectSelectedTags(in: nodes, into: &found, stopsAtFirst: false)
    return Set(found)
}

private func collectSelectedTags(in nodes: [ViewNode], into found: inout [EngineTag], stopsAtFirst: Bool) {
    for node in nodes {
        collectSelectedTags(below: node, into: &found, stopsAtFirst: stopsAtFirst)
        if stopsAtFirst, !found.isEmpty { return }
    }
}

private func collectSelectedTags(below node: ViewNode, into found: inout [EngineTag], stopsAtFirst: Bool) {
    if selectionContainerAPIs.contains(node.api) { return }
    switch node.api {
    case tagAPI where node.isActiveTag:
        if node.isSelectedTag { found.append(EngineTag(action: node.action(3))) }
    case implicitTagAPI:
        for element in node.views(0) {
            if node.isActiveTag, node.isSelectedTag, !element.hasActiveExplicitTag {
                found.append(EngineTag(action: node.action(3)))
            } else {
                collectSelectedTags(below: element, into: &found, stopsAtFirst: stopsAtFirst)
            }
            if stopsAtFirst, !found.isEmpty { return }
        }
    case rowsAPI:
        for row in node.views(0) {
            collectSelectedTags(in: row.views(1), into: &found, stopsAtFirst: stopsAtFirst)
            if stopsAtFirst, !found.isEmpty { return }
        }
    case branchesAPI:
        collectSelectedTags(in: node.views(1), into: &found, stopsAtFirst: stopsAtFirst)
    case _ where apisListingTheirContentAsElements.contains(node.api):
        collectSelectedTags(in: firstViewsArgument(of: node) ?? [], into: &found, stopsAtFirst: stopsAtFirst)
    default:
        guard case .view(let receiver)? = node.argumentValue(0) else { return }
        collectSelectedTags(below: receiver, into: &found, stopsAtFirst: stopsAtFirst)
    }
}

private func firstViewsArgument(of node: ViewNode) -> [ViewNode]? {
    for argument in node.arguments {
        if case .views(let children)? = argument { return children }
    }
    return nil
}

struct TaggedView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.isActiveTag {
            if drawsAsNativeLink {
                NavigationLink(value: EngineTag(action: node.action(3))) { subject }
            } else {
                subject.tag(EngineTag(action: node.action(3)), includeOptional: false)
            }
        } else {
            subject
        }
    }

    private var drawsAsNativeLink: Bool {
        #if os(iOS)
        tokens.usesNativeChrome && node.bool(4) == true
        #else
        false
        #endif
    }

    @ViewBuilder
    private var subject: some View {
        if case .views(let views)? = node.argumentValue(0) {
            ChildViews(nodes: views, tokens: tokens)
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

@MainActor
final class LatestLinkSelection {
    var shown: EngineTag?
    var chosen: EngineTag??
    var writes = 0
}

struct SelectionListContainer: View {
    let node: ViewNode
    let tokens: RenderContext
    @State private var latestLinkSelection = LatestLinkSelection()
    @State private var expiredLinkSelections = 0

    var body: some View {
        let list = node.bool(3) == true ? AnyView(listOfMany) : AnyView(listOfOne)
        tokens.decorate(list, ControlIdentity(isAction: false, id: node.int(2) ?? 0))
    }

    private var listOfOne: some View {
        let selected = selectedTag(in: node.views(0))
        let perform = tokens.perform
        let clear = node.action(1)
        let selection: Binding<EngineTag?>
        if usesLatestLinkSelection {
            selection = linkSelection(selected: selected, perform: perform, clear: clear)
        } else {
            selection = Binding(get: { selected }, set: { tag in MainActor.assumeIsolated { perform(tag?.action ?? clear) } })
        }
        return List(selection: selection) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
    }

    private var usesLatestLinkSelection: Bool {
        #if os(iOS)
        node.bool(4) == true
        #else
        false
        #endif
    }

    private func linkSelection(selected: EngineTag?, perform: @escaping @MainActor (Int) -> Void, clear: Int) -> Binding<EngineTag?> {
        let latest = latestLinkSelection
        let expired = $expiredLinkSelections
        _ = expiredLinkSelections
        latest.shown = selected
        if latest.chosen == .some(selected) {
            latest.chosen = nil
        }
        return Binding(
            get: { MainActor.assumeIsolated { latest.chosen ?? latest.shown } },
            set: { tag in
                MainActor.assumeIsolated {
                    latest.writes += 1
                    let write = latest.writes
                    latest.chosen = .some(tag)
                    perform(tag?.action ?? clear)
                    DispatchQueue.main.async {
                        MainActor.assumeIsolated {
                            guard latest.writes == write, latest.chosen != nil else { return }
                            latest.chosen = nil
                            expired.wrappedValue += 1
                        }
                    }
                }
            }
        )
    }

    private var listOfMany: some View {
        let selected = selectedTags(in: node.views(0))
        let performAll = tokens.performAll
        let clear = node.action(1)
        let selection = Binding<Set<EngineTag>>(get: { selected }, set: { tags in
            let chosen = tags.map(\.action).sorted()
            MainActor.assumeIsolated { performAll([clear] + chosen) }
        })
        return List(selection: selection) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
    }
}

let splitViewAPI = -35
let splitSidebarWidth: CGFloat = 200
let splitContentWidth: CGFloat = 240

struct SplitViewContainer: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        HStack(spacing: 0) {
            SplitColumn(views: node.views(0), tokens: tokens)
                .frame(width: splitSidebarWidth)
            Divider()
            if case .views(let content)? = node.argumentValue(1) {
                SplitColumn(views: content, tokens: tokens)
                    .frame(width: splitContentWidth)
                Divider()
            }
            SplitColumn(views: node.views(2), tokens: tokens)
                .frame(minWidth: 0, maxWidth: .infinity)
        }
    }
}

struct SplitColumn: View {
    let views: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        VStack(spacing: 0) {
            if tokens.showsNavigationBars, !holdsItsOwnStack {
                NavigationBar(content: NavigationBarContent(scanning: views), isPushed: false, back: -1, tokens: tokens)
            }
            ChildViews(nodes: views, tokens: tokens)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
        }
    }

    private var holdsItsOwnStack: Bool {
        views.count == 1 && views.first?.api == navigationContainerAPI
    }
}
