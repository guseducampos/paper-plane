import EngineVM
import SwiftUI

let presentationAPI = -31
let presentationLayerAPI = -32
let presentationRootAPI = -33

let presentationMargin: CGFloat = 20
let dialogWidth: CGFloat = 280
let sheetMinimumWidth: CGFloat = 320

enum PresentationKind: Int {
    case sheet
    case alert
    case confirmationDialog
    case popover
}

enum PresentedIdentity: Hashable {
    case flag
    case number(Int)
    case text(String)
}

extension ViewNode {
    var presentedIdentity: PresentedIdentity? {
        guard bool(1) == true else { return nil }
        if let number = int(3) { return .number(number) }
        if let text = string(4) { return .text(text) }
        return .flag
    }

    var presentationLayers: [ViewNode] {
        views(1).flatMap { rows in rows.views(0).flatMap { $0.views(1) } }
    }

    var layerArgumentsShownToTheUser: [ViewArgument?] {
        [argumentValue(2), argumentValue(4), argumentValue(5), argumentValue(6)]
    }
}

struct PresentedReceiver: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if case .action(let onDismiss)? = node.argumentValue(2) {
            let performUnattended = tokens.performUnattended
            renderView(node.view(0), tokens)
                .onChange(of: node.presentedIdentity) { old, new in
                    guard old != nil, old != new else { return }
                    performUnattended(onDismiss)
                }
        } else {
            renderView(node.view(0), tokens)
        }
    }
}

struct PresentationRoot: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        NodeView(node: node.view(0), tokens: tokens)
            .overlay {
                ZStack {
                    ChildViews(nodes: node.views(1), tokens: tokens)
                }
            }
    }
}

struct PresentationLayer: View {
    let node: ViewNode
    let tokens: RenderContext

    private var kind: PresentationKind {
        PresentationKind(rawValue: node.int(0) ?? 0) ?? .sheet
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                dimming
                card(in: proxy.size)
                    .padding(.top, presentationMargin)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
        }
        .clipped()
    }

    private var dimming: some View {
        let perform = tokens.perform
        let close = node.action(3)
        let closesOnTap = kind == .popover
        return Color.black.opacity(0.2)
            .contentShape(Rectangle())
            .onTapGesture {
                if closesOnTap { perform(close) }
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func card(in size: CGSize) -> some View {
        let width = max(size.width - presentationMargin * 2, 0)
        let height = max(size.height - presentationMargin * 2, 0)
        switch kind {
        case .sheet, .popover:
            VStack(spacing: 0) {
                ChildViews(nodes: node.views(2), tokens: tokens)
            }
            .frame(minWidth: min(sheetMinimumWidth, width), maxWidth: width, maxHeight: height)
            .fixedSize()
            .background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 12)
        case .alert, .confirmationDialog:
            dialog
                .frame(width: min(dialogWidth, width))
                .frame(maxHeight: height)
                .background(Color(nsColor: .windowBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(radius: 12)
        }
    }

    private var dialog: some View {
        let close = node.action(3)
        let base = tokens
        var actionTokens = tokens
        actionTokens.perform = { action in base.performAll([action, close]) }
        let actions = node.views(6)
        let showsTitle = node.bool(8) != false
        return ScrollView {
            VStack(spacing: 10) {
                if showsTitle {
                    ChildViews(nodes: node.views(4), tokens: tokens)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
                ChildViews(nodes: node.views(5), tokens: tokens)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                VStack(spacing: 6) {
                    ChildViews(nodes: actions, tokens: actionTokens)
                    if actions.isEmpty, kind == .alert {
                        dismissButton("OK", role: nil)
                    }
                    if kind == .confirmationDialog, node.bool(7) != true {
                        dismissButton("Cancel", role: .cancel)
                    }
                }
                .controlSize(.large)
                .buttonStyle(.bordered)
            }
            .padding(16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func dismissButton(_ title: LocalizedStringKey, role: ButtonRole?) -> some View {
        let perform = tokens.perform
        let close = node.action(3)
        let button = Button(title, role: role) { perform(close) }
            .frame(maxWidth: .infinity)
        return tokens.decorate(AnyView(button), ControlIdentity(isAction: true, id: close))
    }
}
