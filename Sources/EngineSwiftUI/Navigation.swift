import EngineBytecode
import EngineVM
import SwiftUI

let navigationContainerAPI = -19
let navigationScreenAPI = -20
let navigationTitleAPI = -21
let navigationLinkAPI = -22
let toolbarAPI = -23
let toolbarItemAPI = -24
let searchableAPI = -25
let navigationSearchRowHeight: CGFloat = 32

let navigationBarHeight: CGFloat = 38
let navigationBarMinimumPushedWidth: CGFloat = 80

struct NavigationBarContent: Equatable {
    var title: ViewNode?
    var subtitle: ViewNode?
    var leading: [ViewNode] = []
    var center: [ViewNode] = []
    var trailing: [ViewNode] = []
    var search: ViewNode?

    init(scanning nodes: [ViewNode]) {
        for node in nodes {
            scan(node)
        }
    }

    private mutating func scan(_ node: ViewNode) {
        guard node.api != navigationContainerAPI, node.api != tabViewAPI, node.api != splitViewAPI else { return }
        if node.api == navigationTitleAPI {
            if node.int(1) == 1 {
                subtitle = subtitle ?? node.view(2)
            } else {
                title = title ?? node.view(2)
            }
        }
        if node.api == searchableAPI {
            search = search ?? node
        }
        if node.api == toolbarAPI {
            for item in node.views(1) {
                switch item.int(0) {
                case 1: leading += item.views(1)
                case 2: center += item.views(1)
                default: trailing += item.views(1)
                }
            }
            scan(node.view(0))
            return
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: scan(child)
            case .views(let children)?: children.forEach { scan($0) }
            default: continue
            }
        }
    }
}

struct NavigationLevel {
    let serial: Int
    let views: [ViewNode]
    var isPresented = false
    var itemChanges = 0
}

extension ViewNode {
    var navigationDepth: Int {
        int(2) ?? 0
    }

    var navigationLevels: [NavigationLevel] {
        let depth = navigationDepth
        let screens = navigationScreens
        let pushed = (0..<max(depth, 0)).map { index in
            let screen = screens.first { $0.int(0) == index }
            return NavigationLevel(
                serial: screen?.int(2) ?? -1 - index,
                views: screen?.views(1) ?? [],
                isPresented: screen?.bool(3) == true,
                itemChanges: screen?.int(4) ?? 0
            )
        }
        return [NavigationLevel(serial: 0, views: views(0))] + pushed
    }

    private var navigationScreens: [ViewNode] {
        var found: [ViewNode] = []
        func collect(_ node: ViewNode) {
            if node.api == navigationScreenAPI {
                found.append(node)
                return
            }
            for argument in node.arguments {
                switch argument {
                case .view(let child)?: collect(child)
                case .views(let children)?: children.forEach(collect)
                default: continue
                }
            }
        }
        views(1).forEach(collect)
        return found
    }

    public var argumentsShownToTheUser: [ViewArgument?] {
        switch api {
        case navigationContainerAPI: navigationLevels.map { .views($0.views) }
        case navigationScreenAPI: []
        case toolbarAPI, searchableAPI, tagAPI, implicitTagAPI, presentationAPI, navigationDestinationSiteAPI: [arguments.first ?? nil]
        case presentationLayerAPI: layerArgumentsShownToTheUser
        case selectionListAPI, listEditingViewAPI, computedBindingAPI, taskModifierAPI, refreshableAPI, keyboardTypeAPI, textContentTypeAPI, timerReceiverViewAPI, spatialTapGestureAPI, dragGestureAPI: [arguments.first ?? nil]
        case tabViewAPI: [.views(shownTabContent)]
        default: arguments
        }
    }
}

struct NavigationContainer: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let levels = node.navigationLevels
        let top = levels.count - 1
        VStack(spacing: 0) {
            if tokens.showsNavigationBars {
                NavigationBar(content: NavigationBarContent(scanning: levels[top].views), isPushed: top > 0, back: node.action(3), tokens: tokens)
            }
            ZStack {
                ForEach(levels.indices, id: \.self) { index in
                    CoveredLevel(views: levels[index].views, isCovered: index != top, tokens: tokens)
                        .id(levels[index].serial)
                }
            }
            .frame(maxWidth: tokens.isInlineCard ? .infinity : nil, maxHeight: tokens.isInlineCard ? .infinity : nil, alignment: .top)
        }
        .frame(maxWidth: tokens.isInlineCard ? .infinity : nil, alignment: .top)
        .writingBackDroppedScreens(node, tokens)
        .stoppingWhenDrawnNatively(node, tokens)
    }
}

extension View {
    @ViewBuilder
    func stoppingWhenDrawnNatively(_ node: ViewNode, _ tokens: RenderContext) -> some View {
        if node.bool(navigationNativeArgument) == true {
            let stop = tokens.stopForLayout
            Color.clear.onAppear { stop?(.navigationChromeMismatch) }
        } else {
            self
        }
    }
}

extension View {
    func writingBackDroppedScreens(_ node: ViewNode, _ tokens: RenderContext) -> some View {
        let performAfterThisUpdate = tokens.performAfterThisUpdate
        return onChange(of: node.int(6) ?? 0) {
            guard node.bool(5) == true, case .action(let writeBack)? = node.argumentValue(4) else { return }
            performAfterThisUpdate(writeBack)
        }
    }
}

struct CoveredLevel: View {
    let views: [ViewNode]
    let isCovered: Bool
    let tokens: RenderContext

    var body: some View {
        ChildViews(nodes: views, tokens: tokens)
            .frame(width: isCovered ? 0 : nil, height: isCovered ? 0 : nil)
            .opacity(isCovered ? 0 : 1)
            .allowsHitTesting(!isCovered)
            .accessibilityHidden(isCovered)
    }
}

struct NavigationBar: View {
    let content: NavigationBarContent
    let isPushed: Bool
    let back: Int
    let tokens: RenderContext

    var body: some View {
        let height = navigationBarHeight + (content.search == nil ? 0 : navigationSearchRowHeight)
        Color.clear
            .frame(minWidth: isPushed ? navigationBarMinimumPushedWidth : 0, minHeight: height, maxHeight: height)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    titleRow
                        .frame(minWidth: 0, maxWidth: .infinity, minHeight: navigationBarHeight - 1, maxHeight: navigationBarHeight - 1, alignment: .leading)
                    if let search = content.search {
                        searchRow(search)
                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: navigationSearchRowHeight, maxHeight: navigationSearchRowHeight)
                    }
                    Divider()
                }
            }
            .clipped()
    }

    private var titleRow: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                if isPushed {
                    backButton
                        .fixedSize()
                        .layoutPriority(3)
                }
                items(content.leading)
            }
            .layoutPriority(2)
            Spacer(minLength: 4)
            if content.center.isEmpty {
                titles
            } else {
                items(content.center)
            }
            Spacer(minLength: 4)
            items(content.trailing)
                .layoutPriority(1)
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private func searchRow(_ node: ViewNode) -> some View {
        if let binding = tokens.stringBinding(node, 1), case .stringBinding(let id, _)? = node.argumentValue(1) {
            let prompt = node.arguments.count > 2 && node.arguments[2] != nil ? renderText(node.view(2), tokens) : systemTitle("Search")
            let field = HStack(spacing: 4) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("", text: binding, prompt: prompt)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1)
            }
            .padding(.horizontal, 8)
            tokens.decorate(AnyView(field), ControlIdentity(isAction: false, id: id))
        }
    }

    private func items(_ nodes: [ViewNode]) -> some View {
        HStack(spacing: 6) {
            ChildViews(nodes: nodes, tokens: tokens)
        }
        .lineLimit(1)
    }

    @ViewBuilder
    private var titles: some View {
        VStack(spacing: 0) {
            if let title = content.title {
                renderText(title, tokens)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if let subtitle = content.subtitle {
                renderText(subtitle, tokens)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
    }

    private var backButton: some View {
        let perform = tokens.perform
        let back = back
        let button = Button(action: { perform(back) }) {
            Label { systemTitle("Back") } icon: { Image(systemName: "chevron.backward") }
        }
        .buttonStyle(.borderless)
        return tokens.decorate(AnyView(button), ControlIdentity(isAction: true, id: back))
    }
}

struct NavigationLinkView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let perform = tokens.perform
        let push = node.action(1)
        if node.bool(3) == true {
            Button(action: { perform(push) }) {
                ChildViews(nodes: node.views(0), tokens: tokens)
                    .contentShape(Rectangle())
            }
            .disabled(node.bool(2) != true)
            .buttonStyle(.plain)
        } else {
            Button(action: { perform(push) }) {
                ChildViews(nodes: node.views(0), tokens: tokens)
            }
            .disabled(node.bool(2) != true)
        }
    }
}

let tabViewAPI = -26
let tabAPI = -27

struct TabViewContainer: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.bool(3) == true {
            taggedTabs
        } else if node.int(0) == 0 {
            tabs
        } else {
            TabView {
                ChildViews(nodes: node.views(1), tokens: tokens)
            }
        }
    }

    @ViewBuilder
    private var taggedTabs: some View {
        let perform = tokens.perform
        let children = node.views(1)
        if node.int(0) == 0 {
            let selected = EngineTag(action: children.first { $0.bool(6) == true }?.action(7) ?? noSelectedTag.action)
            TabView(selection: Binding(get: { selected }, set: { tag in MainActor.assumeIsolated { perform(tag.action) } })) {
                ForEach(children.indices, id: \.self) { index in
                    TabItem(node: children[index], value: EngineTag(action: children[index].action(7)), tokens: tokens).content
                }
            }
        } else {
            let selected = selectedTagAmongElements(children)?.tag ?? noSelectedTag
            TabView(selection: Binding(get: { selected }, set: { tag in MainActor.assumeIsolated { perform(tag.action) } })) {
                ChildViews(nodes: children, tokens: tokens)
            }
        }
    }

    @ViewBuilder
    private var tabs: some View {
        let tabs = node.views(1)
        if let selection = tokens.intBinding(node, 2) {
            TabView(selection: selection) {
                ForEach(tabs.indices, id: \.self) { index in
                    TabItem(node: tabs[index], value: tabs[index].int(4) ?? 0, tokens: tokens).content
                }
            }
        } else if let selection = tokens.stringBinding(node, 2) {
            TabView(selection: selection) {
                ForEach(tabs.indices, id: \.self) { index in
                    TabItem(node: tabs[index], value: tabs[index].string(4) ?? "", tokens: tokens).content
                }
            }
        } else {
            TabView {
                ForEach(tabs.indices, id: \.self) { index in
                    UnselectedTabItem(node: tabs[index], tokens: tokens).content
                }
            }
        }
    }
}

@MainActor
struct UnselectedTabItem {
    let node: ViewNode
    let tokens: RenderContext

    @TabContentBuilder<Never>
    var content: some TabContent<Never> {
        if let badge = node.int(5) {
            labeled.badge(badge)
        } else {
            labeled
        }
    }

    @TabContentBuilder<Never>
    private var labeled: some TabContent<Never> {
        let image = node.string(2) ?? ""
        let views = node.views(3)
        let tokens = tokens
        if node.int(0) == 1, let key = node.key(1, tokens) {
            Tab {
                ChildViews(nodes: views, tokens: tokens)
            } label: {
                Label { isolatedText(key) } icon: { Image(systemName: image) }
            }
        } else {
            Tab(node.string(1) ?? "", systemImage: image) {
                ChildViews(nodes: views, tokens: tokens)
            }
        }
    }
}

@MainActor
struct TabItem<Value: Hashable> {
    let node: ViewNode
    let value: Value
    let tokens: RenderContext

    @TabContentBuilder<Value>
    var content: some TabContent<Value> {
        if let badge = node.int(5) {
            labeled.badge(badge)
        } else {
            labeled
        }
    }

    @TabContentBuilder<Value>
    private var labeled: some TabContent<Value> {
        let image = node.string(2) ?? ""
        let views = node.views(3)
        let tokens = tokens
        if node.int(0) == 1, let key = node.key(1, tokens) {
            Tab(value: value) {
                ChildViews(nodes: views, tokens: tokens)
            } label: {
                Label { isolatedText(key) } icon: { Image(systemName: image) }
            }
        } else {
            Tab(node.string(1) ?? "", systemImage: image, value: value) {
                ChildViews(nodes: views, tokens: tokens)
            }
        }
    }
}

extension ViewNode {
    var shownTabContent: [ViewNode] {
        if bool(3) == true {
            return taggedTabContent
        }
        guard int(0) == 0 else { return Array(views(1).prefix(1)) }
        let tabs = views(1)
        let selected: ViewNode?
        switch argumentValue(2) {
        case .intBinding(_, let value)?: selected = tabs.first { $0.int(4) == value }
        case .stringBinding(_, let value)?: selected = tabs.first { $0.string(4) == value }
        default: selected = tabs.first
        }
        return selected?.views(3) ?? []
    }

    private var taggedTabContent: [ViewNode] {
        let children = views(1)
        if int(0) == 0 {
            return (children.first { $0.bool(6) == true } ?? children.first)?.views(3) ?? []
        }
        if let selected = selectedTagAmongElements(children)?.element { return [selected] }
        return Array(children.prefix(1))
    }
}
