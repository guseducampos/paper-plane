import EngineBytecode
import EngineVM
import Foundation
import SwiftUI

public enum ProgramChrome: Sendable, Equatable {
    case native
    case contained

    public static var platformDefault: ProgramChrome {
        #if os(iOS)
        .native
        #else
        .contained
        #endif
    }

    var drawsNatively: Bool {
        #if os(iOS)
        self == .native
        #else
        false
        #endif
    }
}


@MainActor
final class PresentationGate {
    private var shownItems: [Int: PresentedIdentity] = [:]
    private var recentStarts: [Date] = []
    private(set) var isRefusing = false
    private let refuse: @MainActor (ProgramFailure) -> Void

    init(refuse: @escaping @MainActor (ProgramFailure) -> Void) {
        self.refuse = refuse
    }

    func allows(_ key: Int, identity: PresentedIdentity) -> Bool {
        guard !isRefusing else { return false }
        if shownItems[key] == identity { return true }
        let now = Date()
        recentStarts = recentStarts.filter { now.timeIntervalSince($0) < TimeInterval(presentationRateWindowSeconds) }
        guard recentStarts.count < maximumPresentationsPerWindow else {
            isRefusing = true
            let failure = ProgramFailure(reason: .tooManyPresentations, line: 0, column: 0, message: TrapReason.tooManyPresentations.message)
            let refuse = refuse
            RunLoop.main.perform { MainActor.assumeIsolated { refuse(failure) } }
            return false
        }
        recentStarts.append(now)
        shownItems[key] = identity
        return true
    }

    func ended(_ key: Int) {
        shownItems[key] = nil
    }
}

@MainActor
func nativeChrome(_ node: ViewNode, _ tokens: RenderContext) -> AnyView? {
    #if os(iOS)
    guard tokens.usesNativeChrome else { return nil }
    switch node.api {
    case navigationContainerAPI: return AnyView(NativeNavigationStack(node: node, tokens: tokens))
    case navigationTitleAPI: return AnyView(NativeTitle(node: node, tokens: tokens))
    case navigationLinkAPI where node.bool(2) == true: return tokens.control(AnyView(NativeLink(node: node, tokens: tokens)), node)
    case toolbarAPI: return AnyView(NativeToolbar(node: node, tokens: tokens))
    case searchableAPI: return AnyView(NativeSearchable(node: node, tokens: tokens))
    case presentationAPI: return AnyView(NativePresentedReceiver(node: node, tokens: tokens))
    case presentationRootAPI: return AnyView(NativePresentationRoot(node: node, tokens: tokens))
    case splitViewAPI: return AnyView(NativeSplitView(node: node, tokens: tokens))
    default: return nil
    }
    #else
    return nil
    #endif
}

enum NativeEntry: Hashable {
    case screen(Int)
    case link(Int)
}

extension EnvironmentValues {
    @Entry var casesTakenByStackPushes: Set<Int>? = nil
}

struct NativeStackWrites {
    let pushLink: @MainActor (Int) -> Void
    let pop: @MainActor (Int) -> Void
}

@MainActor
final class NativeStackKeys: ObservableObject {
    var keys: [Int: NativeEntry] = [:]
    var pending: NativeEntry?
    private var shownViews: [NativeEntry: [ViewNode]] = [:]
    private var poppedViews: [NativeEntry: [ViewNode]] = [:]
    private var writes: NativeStackWrites?
    private var isShowing = false

    var path: [NativeEntry] = [] {
        didSet {
            guard !isShowing else { return }
            answer(path, over: oldValue)
        }
    }

    func show(_ current: [NativeEntry], answering writes: NativeStackWrites) {
        self.writes = writes
        pending = nil
        guard path != current else { return }
        isShowing = true
        path = current
        isShowing = false
    }

    private func answer(_ written: [NativeEntry], over shown: [NativeEntry]) {
        if written.count == shown.count + 1, Array(written.dropLast()) == shown, case .link(let push)? = written.last {
            pending = .link(push)
            writes?.pushLink(push)
        } else if written.count < shown.count, Array(shown.prefix(written.count)) == written {
            writes?.pop(shown.count - written.count)
        }
    }

    func views(for path: [NativeEntry], _ levels: [[ViewNode]]) -> [NativeEntry: [ViewNode]] {
        let current = Dictionary(zip(path, levels), uniquingKeysWith: { first, _ in first })
        if current.keys.contains(where: { shownViews[$0] == nil && poppedViews[$0] == nil }) {
            poppedViews = [:]
        }
        for (entry, views) in shownViews where current[entry] == nil {
            poppedViews[entry] = views
        }
        shownViews = current
        return current.merging(poppedViews) { shown, _ in shown }
    }

    func entries(for levels: [NavigationLevel]) -> [NativeEntry] {
        let serials = Set(levels.map(\.serial))
        keys = keys.filter { serials.contains($0.key) }
        return levels.enumerated().map { index, level in
            if let known = keys[level.serial] { return known }
            let entry: NativeEntry
            if index == levels.count - 1, let pending {
                entry = pending
                self.pending = nil
            } else {
                entry = .screen(level.serial)
            }
            keys[level.serial] = entry
            return entry
        }
    }
}

#if os(iOS)
extension RenderContext {
    var insideProgramStack: RenderContext {
        var inside = self
        inside.ownsNavigationStack = true
        return inside
    }

    var insideProgramPresentation: RenderContext {
        var inside = self
        inside.ownsPresentation = true
        inside.ownsNavigationStack = false
        return inside
    }
}

struct NativeNavigationStack: View {
    let node: ViewNode
    let tokens: RenderContext
    @StateObject private var registry = NativeStackKeys()

    var body: some View {
        let levels = node.navigationLevels
        let pushed = Array(levels.dropFirst())
        let path = registry.entries(for: pushed)
        let byEntry = registry.views(for: path, pushed.map(\.views))
        let _ = registry.show(path, answering: writes)
        let tokens = tokens.insideProgramStack
        NavigationStack(path: $registry.path) {
            ChildViews(nodes: levels[0].views, tokens: tokens)
                .navigationDestination(for: NativeEntry.self) { entry in
                    SandboxedChildViews(nodes: byEntry[entry] ?? [], tokens: tokens)
                }
        }
        .environment(\.casesTakenByStackPushes, Set(node.integers(navigationTakenCasesArgument) ?? []))
        .writingBackDroppedScreens(node, tokens)
    }

    private var writes: NativeStackWrites {
        let tokens = tokens
        let back = node.action(3)
        return NativeStackWrites(
            pushLink: { tokens.perform($0) },
            pop: { levels in tokens.performAll(Array(repeating: back, count: levels)) }
        )
    }
}

struct RefusedNavigationValue: Hashable {
    let push: Int
}

struct NativeLink: View {
    let node: ViewNode
    let tokens: RenderContext
    @Environment(\.casesTakenByStackPushes) private var takenCases

    var body: some View {
        isRefused ? link(to: RefusedNavigationValue(push: node.action(1))) : link(to: NativeEntry.link(node.action(1)))
    }

    private func link<Value: Hashable>(to value: Value) -> NavigationLink<ChildViews, Never> {
        NavigationLink(value: value) {
            ChildViews(nodes: node.views(0), tokens: tokens)
        }
    }

    private var isRefused: Bool {
        guard let takenCases, let entryCase = node.int(navigationLinkEntryCaseArgument), entryCase != navigationLinkEntryCase else { return false }
        return !takenCases.contains(entryCase)
    }
}

struct NativeTitle: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.int(1) == 1 {
            renderView(node.view(0), tokens).navigationSubtitle(renderText(node.view(2), tokens))
        } else {
            renderView(node.view(0), tokens).navigationTitle(renderText(node.view(2), tokens))
        }
    }
}

@MainActor
let nativeToolbarPlacements: [ToolbarItemPlacement] = [
    .automatic, .primaryAction, .secondaryAction, .confirmationAction, .destructiveAction, .navigation,
    .cancellationAction, .principal, .status, .topBarLeading, .topBarTrailing, .bottomBar, .keyboard,
]

@MainActor
final class ToolbarItemsBox: ObservableObject {
    private(set) var items: [ViewNode] = []
    private(set) var tokens: RenderContext?

    func update(_ items: [ViewNode], _ tokens: RenderContext) {
        let changed = items != self.items || tokens != self.tokens
        self.items = items
        self.tokens = tokens
        guard changed else { return }
        RunLoop.main.perform { MainActor.assumeIsolated { self.objectWillChange.send() } }
    }
}

struct NativeToolbar: View {
    let node: ViewNode
    let tokens: RenderContext
    @StateObject private var box = ToolbarItemsBox()

    var body: some View {
        let items = node.views(1)
        let box = box
        box.update(items, tokens)
        return renderView(node.view(0), tokens).toolbar {
            ForEach(items.indices, id: \.self) { index in
                ToolbarItemGroup(placement: placement(of: items[index])) {
                    NativeToolbarItem(box: box, index: index)
                }
            }
        }
    }

    private func placement(of item: ViewNode) -> ToolbarItemPlacement {
        let code = item.int(2) ?? 0
        return nativeToolbarPlacements.indices.contains(code) ? nativeToolbarPlacements[code] : .automatic
    }
}

struct NativeToolbarItem: View {
    @ObservedObject var box: ToolbarItemsBox
    let index: Int

    var body: some View {
        if box.items.indices.contains(index), let tokens = box.tokens {
            SandboxedChildViews(nodes: box.items[index].views(1), tokens: tokens)
        }
    }
}

struct NativeSearchable: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let content = renderView(node.view(0), tokens)
        if let binding = tokens.stringBinding(node, 1) {
            if node.arguments.count > 2, node.arguments[2] != nil {
                content.searchable(text: binding, prompt: renderText(node.view(2), tokens))
            } else {
                content.searchable(text: binding)
            }
        } else {
            content
        }
    }
}

struct NativeSplitView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        columns.environment(\.casesTakenByStackPushes, nil)
    }

    @ViewBuilder
    private var columns: some View {
        let tokens = tokens.insideProgramStack
        if case .views(let content)? = node.argumentValue(1) {
            NavigationSplitView {
                ChildViews(nodes: node.views(0), tokens: tokens)
            } content: {
                ChildViews(nodes: content, tokens: tokens)
            } detail: {
                ChildViews(nodes: node.views(2), tokens: tokens)
            }
        } else {
            NavigationSplitView {
                ChildViews(nodes: node.views(0), tokens: tokens)
            } detail: {
                ChildViews(nodes: node.views(2), tokens: tokens)
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var presentationLayers: [Int: ViewNode] = [:]
}

struct NativePresentationRoot: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        NodeView(node: node.view(0), tokens: tokens)
            .environment(\.presentationLayers, layersByKey)
    }

    private var layersByKey: [Int: ViewNode] {
        var layers: [Int: ViewNode] = [:]
        for rows in node.views(1) {
            for row in rows.views(0) {
                guard case .number(let key, _) = row.elementID, let layer = row.views(1).first else { continue }
                layers[key] = layer
            }
        }
        return layers
    }
}

struct DialogActions: View {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            renderView(nodes[index], tokens)
        }
        .environment(\.openURL, tokens.sandboxOpenURL ?? discardingOpenURL)
    }
}

struct NativePresentedItem: Identifiable, Hashable {
    let id: PresentedIdentity
}

@MainActor
final class RetainedLayer {
    var layer: ViewNode?
    var isShown = false
}

struct NativePresentedReceiver: View {
    let node: ViewNode
    let tokens: RenderContext
    @Environment(\.presentationLayers) private var layers
    @State private var retained = RetainedLayer()

    private var kind: PresentationKind {
        PresentationKind(rawValue: node.int(6) ?? 0) ?? .sheet
    }

    private var key: Int {
        node.int(5) ?? -1
    }

    private var currentLayer: ViewNode? {
        guard node.bool(1) == true else { return nil }
        return layers[key]
    }

    var body: some View {
        let layer = currentLayer
        let shown = retaining(layer)
        let base = renderView(node.view(0), tokens)
            .onChange(of: layer == nil) { _, isClosed in
                if isClosed { closed() }
            }
        let tokens = tokens.insideProgramPresentation
        switch kind {
        case .sheet:
            base.sheet(item: itemBinding(layer), onDismiss: dismissed) { _ in
                SandboxedChildViews(nodes: shown?.views(2) ?? [], tokens: tokens)
            }
        case .fullScreenCover:
            base.fullScreenCover(item: itemBinding(layer), onDismiss: dismissed) { _ in
                SandboxedChildViews(nodes: shown?.views(2) ?? [], tokens: tokens)
            }
        case .popover:
            base.popover(item: itemBinding(layer)) { _ in
                SandboxedChildViews(nodes: shown?.views(2) ?? [], tokens: tokens)
            }
        case .alert:
            base.alert(title(of: shown), isPresented: flagBinding(layer)) {
                DialogActions(nodes: shown?.views(6) ?? [], tokens: tokens)
            } message: {
                message(of: shown)
            }
        case .confirmationDialog:
            base.confirmationDialog(title(of: shown), isPresented: flagBinding(layer), titleVisibility: shown?.bool(8) == false ? .hidden : .visible) {
                DialogActions(nodes: shown?.views(6) ?? [], tokens: tokens)
            } message: {
                message(of: shown)
            }
        }
    }

    private func retaining(_ layer: ViewNode?) -> ViewNode? {
        retained.isShown = layer != nil
        if let layer {
            retained.layer = layer
        }
        return layer ?? retained.layer
    }

    private func title(of layer: ViewNode?) -> Text {
        guard let title = layer?.views(4).first else { return Text(verbatim: "") }
        return renderText(title, tokens)
    }

    @ViewBuilder
    private func message(of layer: ViewNode?) -> some View {
        if let message = layer?.views(5).first {
            renderText(message, tokens)
        }
    }

    private func isAllowed(_ layer: ViewNode?) -> Bool {
        guard layer != nil, let identity = node.presentedIdentity else { return false }
        return tokens.presentationGate?.allows(key, identity: identity) ?? true
    }

    private func itemBinding(_ layer: ViewNode?) -> Binding<NativePresentedItem?> {
        let identity = node.presentedIdentity
        let isShown = isAllowed(layer)
        let close = closeAction(layer)
        let retained = retained
        return Binding(
            get: { isShown ? identity.map(NativePresentedItem.init) : nil },
            set: { item in
                guard item == nil, isShown, MainActor.assumeIsolated({ retained.isShown }), let close else { return }
                MainActor.assumeIsolated { tokens.perform(close) }
            }
        )
    }

    private func flagBinding(_ layer: ViewNode?) -> Binding<Bool> {
        let isShown = isAllowed(layer)
        let close = closeAction(layer)
        let retained = retained
        return Binding(
            get: { isShown },
            set: { presented in
                guard !presented, isShown, MainActor.assumeIsolated({ retained.isShown }), let close else { return }
                MainActor.assumeIsolated { tokens.perform(close) }
            }
        )
    }

    private func closeAction(_ layer: ViewNode?) -> Int? {
        layer.map { $0.action(3) }
    }

    private func closed() {
        tokens.presentationGate?.ended(key)
        if kind == .alert || kind == .confirmationDialog || kind == .popover {
            retained.layer = nil
        }
    }

    private func dismissed() {
        retained.layer = nil
        if case .action(let onDismiss)? = node.argumentValue(2) {
            tokens.performUnattended(onDismiss)
        }
    }
}
#endif
