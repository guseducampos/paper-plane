import EngineVM
import SwiftUI

let navigationContainerAPI = -19
let navigationScreenAPI = -20
let navigationTitleAPI = -21
let navigationLinkAPI = -22

let navigationBarHeight: CGFloat = 38

struct NavigationBarContent: Equatable {
    var title: ViewNode?
    var subtitle: ViewNode?

    init(scanning nodes: [ViewNode]) {
        for node in nodes {
            scan(node)
        }
    }

    private mutating func scan(_ node: ViewNode) {
        guard node.api != navigationContainerAPI else { return }
        if node.api == navigationTitleAPI {
            if node.int(1) == 1 {
                subtitle = subtitle ?? node.view(2)
            } else {
                title = title ?? node.view(2)
            }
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
            return NavigationLevel(serial: screen?.int(2) ?? -1 - index, views: screen?.views(1) ?? [])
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
        Color.clear
            .frame(height: navigationBarHeight)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    titleRow.frame(height: navigationBarHeight - 1)
                    Divider()
                }
            }
    }

    private var titleRow: some View {
        ZStack {
            titles
                .padding(.horizontal, 72)
            HStack(spacing: 8) {
                if isPushed {
                    backButton
                        .fixedSize()
                        .layoutPriority(2)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
        }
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
            Label("Back", systemImage: "chevron.backward")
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
        let button = Button(action: { perform(push) }) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
        .disabled(node.bool(2) != true)
        if node.bool(3) == true {
            button.buttonStyle(.plain)
        } else {
            button
        }
    }
}
