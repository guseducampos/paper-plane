import EngineBytecode
import EngineVM
import Foundation
import SwiftUI

public struct DesignTokens: Sendable, Equatable {
    public var fonts: [String: Font]
    public var colors: [String: Color]
    public var chartPalette: [Color]

    public init(fonts: [String: Font] = [:], colors: [String: Color] = [:], chartPalette: [Color] = []) {
        self.fonts = fonts
        self.colors = colors
        self.chartPalette = chartPalette
    }

    func font(_ name: String) -> Font? {
        fonts[name]
    }

    func color(_ name: String) -> Color? {
        colors[name]
    }
}

final class RenderOwner {}

final class LoadedImageBox: @unchecked Sendable {
    let image: Image

    init(_ image: Image) {
        self.image = image
    }
}

final class RenderShared: @unchecked Sendable {
    var design: DesignTokens
    var packageResources = PackageResourceSet.none
    var displayScale: CGFloat = 1
    var owner: AnyObject
    var perform: @MainActor (Int) -> Void
    var performGesture: @MainActor (Int, GesturePayload) -> Void
    var performInOrder: (@MainActor ([Int]) -> Void)?
    var performUnattended: @MainActor (Int) -> Void
    var performAfterThisUpdate: @MainActor (Int) -> Void
    var performObserver: @MainActor (Int) -> Void
    var performSystemAction: @MainActor (Int) -> Void
    var performListEdit: @MainActor (ListEdit) -> Void
    var write: @MainActor (Int, ViewArgument) -> Void
    var writeThenPerform: (@MainActor (Int, ViewArgument, Int, Bool) -> Void)?
    var pendingValue: @MainActor (Int) -> ViewArgument?
    var startTask: @MainActor (Int) async -> Void
    var decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)?
    var showsNavigationBars: Bool
    var isInlineCard: Bool
    var erasesEachNode: Bool
    var typesChildren: Bool
    var typedChainLedger: TypedChainLedger?
    var usesNativeChrome: Bool
    var nativeNavigation: NativeNavigationRegistry?
    var presentationGate: PresentationGate?
    var sandboxOpenURL: OpenURLAction?
    var loadImage: (@MainActor (String) async -> LoadedImage?)?
    var drawShape: ShapeDrawer?
    var drawCanvas: CanvasDrawer?
    var reportGeometry: (@MainActor (Int, ViewArgument) -> Void)?
    var stopForLayout: (@MainActor (TrapReason) -> Void)?
    var recordsLayoutStops: Bool
    var lazyRows: LazyRowHandlers?
    var lazyRetry: LazyRowRetry?
    var lazyDeliveries: LazyRowDeliveries?
    var lazyRowUnavailable: @MainActor () -> Void
    var lazyRowNeedsABatch: @MainActor () -> Void

    init(
        design: DesignTokens,
        owner: AnyObject,
        perform: @escaping @MainActor (Int) -> Void,
        performGesture: @escaping @MainActor (Int, GesturePayload) -> Void = { _, _ in },
        performInOrder: (@MainActor ([Int]) -> Void)? = nil,
        performUnattended: @escaping @MainActor (Int) -> Void = { _ in },
        performAfterThisUpdate: @escaping @MainActor (Int) -> Void = { _ in },
        performObserver: @escaping @MainActor (Int) -> Void = { _ in },
        performSystemAction: @escaping @MainActor (Int) -> Void = { _ in },
        performListEdit: @escaping @MainActor (ListEdit) -> Void = { _ in },
        write: @escaping @MainActor (Int, ViewArgument) -> Void,
        writeThenPerform: (@MainActor (Int, ViewArgument, Int, Bool) -> Void)? = nil,
        pendingValue: @escaping @MainActor (Int) -> ViewArgument? = { _ in nil },
        startTask: @escaping @MainActor (Int) async -> Void = { _ in },
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)? = nil,
        showsNavigationBars: Bool = true,
        isInlineCard: Bool = false,
        erasesEachNode: Bool = false,
        typesChildren: Bool = false,
        typedChainLedger: TypedChainLedger? = nil,
        usesNativeChrome: Bool = false,
        nativeNavigation: NativeNavigationRegistry? = nil,
        presentationGate: PresentationGate? = nil,
        sandboxOpenURL: OpenURLAction? = nil,
        loadImage: (@MainActor (String) async -> LoadedImage?)? = nil,
        drawShape: ShapeDrawer? = nil,
        drawCanvas: CanvasDrawer? = nil,
        reportGeometry: (@MainActor (Int, ViewArgument) -> Void)? = nil,
        stopForLayout: (@MainActor (TrapReason) -> Void)? = nil,
        recordsLayoutStops: Bool = false,
        lazyRows: LazyRowHandlers? = nil,
        lazyRetry: LazyRowRetry? = nil,
        lazyDeliveries: LazyRowDeliveries? = nil,
        lazyRowUnavailable: @escaping @MainActor () -> Void = {},
        lazyRowNeedsABatch: @escaping @MainActor () -> Void = {}
    ) {
        self.design = design
        self.owner = owner
        self.perform = perform
        self.performGesture = performGesture
        self.performInOrder = performInOrder
        self.performUnattended = performUnattended
        self.performAfterThisUpdate = performAfterThisUpdate
        self.performObserver = performObserver
        self.performSystemAction = performSystemAction
        self.performListEdit = performListEdit
        self.write = write
        self.writeThenPerform = writeThenPerform
        self.pendingValue = pendingValue
        self.startTask = startTask
        self.decorateControl = decorateControl
        self.showsNavigationBars = showsNavigationBars
        self.isInlineCard = isInlineCard
        self.erasesEachNode = erasesEachNode
        self.typesChildren = typesChildren
        self.typedChainLedger = typedChainLedger
        self.usesNativeChrome = usesNativeChrome
        self.nativeNavigation = nativeNavigation
        self.presentationGate = presentationGate
        self.sandboxOpenURL = sandboxOpenURL
        self.loadImage = loadImage
        self.drawShape = drawShape
        self.drawCanvas = drawCanvas
        self.reportGeometry = reportGeometry
        self.stopForLayout = stopForLayout
        self.recordsLayoutStops = recordsLayoutStops
        self.lazyRows = lazyRows
        self.lazyRetry = lazyRetry
        self.lazyDeliveries = lazyDeliveries
        self.lazyRowUnavailable = lazyRowUnavailable
        self.lazyRowNeedsABatch = lazyRowNeedsABatch
    }

    func copy() -> RenderShared {
        let copied = RenderShared(
            design: design,
            owner: owner,
            perform: perform,
            performGesture: performGesture,
            performInOrder: performInOrder,
            performUnattended: performUnattended,
            performAfterThisUpdate: performAfterThisUpdate,
            performObserver: performObserver,
            performSystemAction: performSystemAction,
            performListEdit: performListEdit,
            write: write,
            writeThenPerform: writeThenPerform,
            pendingValue: pendingValue,
            startTask: startTask,
            decorateControl: decorateControl,
            showsNavigationBars: showsNavigationBars,
            isInlineCard: isInlineCard,
            erasesEachNode: erasesEachNode,
            typesChildren: typesChildren,
            typedChainLedger: typedChainLedger,
            usesNativeChrome: usesNativeChrome,
            nativeNavigation: nativeNavigation,
            presentationGate: presentationGate,
            sandboxOpenURL: sandboxOpenURL,
            loadImage: loadImage,
            drawShape: drawShape,
            drawCanvas: drawCanvas,
            reportGeometry: reportGeometry,
            stopForLayout: stopForLayout,
            recordsLayoutStops: recordsLayoutStops,
            lazyRows: lazyRows,
            lazyRetry: lazyRetry,
            lazyDeliveries: lazyDeliveries,
            lazyRowUnavailable: lazyRowUnavailable,
            lazyRowNeedsABatch: lazyRowNeedsABatch
        )
        copied.packageResources = packageResources
        copied.displayScale = displayScale
        return copied
    }
}

struct RenderContext: Equatable {
    var shared: RenderShared
    var loadedImageBox: LoadedImageBox?
    var epoch = 0
    var typedRegionLevel = 0
    var loadedImageID = 0
    var commitKey: CommitKey?
    var insideNestedNativeScreen = false
    var ownsNavigationStack = false
    var ownsPresentation = false

    init(shared: RenderShared, epoch: Int = 0) {
        self.shared = shared
        self.epoch = epoch
    }

    init(
        design: DesignTokens,
        owner: AnyObject,
        epoch: Int = 0,
        perform: @escaping @MainActor (Int) -> Void,
        performGesture: @escaping @MainActor (Int, GesturePayload) -> Void = { _, _ in },
        performInOrder: (@MainActor ([Int]) -> Void)? = nil,
        performUnattended: @escaping @MainActor (Int) -> Void = { _ in },
        write: @escaping @MainActor (Int, ViewArgument) -> Void,
        writeThenPerform: (@MainActor (Int, ViewArgument, Int, Bool) -> Void)? = nil,
        pendingValue: @escaping @MainActor (Int) -> ViewArgument? = { _ in nil },
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)? = nil,
        showsNavigationBars: Bool = true
    ) {
        self.shared = RenderShared(
            design: design,
            owner: owner,
            perform: perform,
            performGesture: performGesture,
            performInOrder: performInOrder,
            performUnattended: performUnattended,
            write: write,
            writeThenPerform: writeThenPerform,
            pendingValue: pendingValue,
            decorateControl: decorateControl,
            showsNavigationBars: showsNavigationBars
        )
        self.epoch = epoch
    }

    private mutating func writableShared() -> RenderShared {
        if !isKnownUniquelyReferenced(&shared) {
            shared = shared.copy()
        }
        return shared
    }

    var design: DesignTokens {
        get { shared.design }
        set { writableShared().design = newValue }
    }

    var packageResources: PackageResourceSet {
        shared.packageResources
    }

    var displayScale: CGFloat {
        get { shared.displayScale }
        set { writableShared().displayScale = newValue }
    }

    var owner: AnyObject {
        get { shared.owner }
        set { writableShared().owner = newValue }
    }

    var perform: @MainActor (Int) -> Void {
        get { shared.perform }
        set { writableShared().perform = newValue }
    }

    var performGesture: @MainActor (Int, GesturePayload) -> Void {
        get { shared.performGesture }
        set { writableShared().performGesture = newValue }
    }

    var performInOrder: (@MainActor ([Int]) -> Void)? {
        get { shared.performInOrder }
        set { writableShared().performInOrder = newValue }
    }

    var performUnattended: @MainActor (Int) -> Void {
        get { shared.performUnattended }
        set { writableShared().performUnattended = newValue }
    }

    var performAfterThisUpdate: @MainActor (Int) -> Void {
        get { shared.performAfterThisUpdate }
        set { writableShared().performAfterThisUpdate = newValue }
    }

    var performObserver: @MainActor (Int) -> Void {
        get { shared.performObserver }
        set { writableShared().performObserver = newValue }
    }

    var performSystemAction: @MainActor (Int) -> Void {
        get { shared.performSystemAction }
        set { writableShared().performSystemAction = newValue }
    }

    var performListEdit: @MainActor (ListEdit) -> Void {
        get { shared.performListEdit }
        set { writableShared().performListEdit = newValue }
    }

    var write: @MainActor (Int, ViewArgument) -> Void {
        get { shared.write }
        set { writableShared().write = newValue }
    }

    var writeThenPerform: (@MainActor (Int, ViewArgument, Int, Bool) -> Void)? {
        get { shared.writeThenPerform }
        set { writableShared().writeThenPerform = newValue }
    }

    var pendingValue: @MainActor (Int) -> ViewArgument? {
        get { shared.pendingValue }
        set { writableShared().pendingValue = newValue }
    }

    var startTask: @MainActor (Int) async -> Void {
        get { shared.startTask }
        set { writableShared().startTask = newValue }
    }

    var decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)? {
        get { shared.decorateControl }
        set { writableShared().decorateControl = newValue }
    }

    var showsNavigationBars: Bool {
        get { shared.showsNavigationBars }
        set { writableShared().showsNavigationBars = newValue }
    }

    var isInlineCard: Bool {
        get { shared.isInlineCard }
        set { writableShared().isInlineCard = newValue }
    }

    var erasesEachNode: Bool {
        get { shared.erasesEachNode }
        set { writableShared().erasesEachNode = newValue }
    }

    var typesChildren: Bool {
        get { shared.typesChildren }
        set { writableShared().typesChildren = newValue }
    }

    var typedChainLedger: TypedChainLedger? {
        get { shared.typedChainLedger }
        set { writableShared().typedChainLedger = newValue }
    }

    var usesNativeChrome: Bool {
        get { shared.usesNativeChrome }
        set { writableShared().usesNativeChrome = newValue }
    }

    var nativeNavigation: NativeNavigationRegistry? {
        get { shared.nativeNavigation }
        set { writableShared().nativeNavigation = newValue }
    }

    var presentationGate: PresentationGate? {
        get { shared.presentationGate }
        set { writableShared().presentationGate = newValue }
    }

    var sandboxOpenURL: OpenURLAction? {
        get { shared.sandboxOpenURL }
        set { writableShared().sandboxOpenURL = newValue }
    }

    var loadImage: (@MainActor (String) async -> LoadedImage?)? {
        get { shared.loadImage }
        set { writableShared().loadImage = newValue }
    }

    var drawShape: ShapeDrawer? {
        get { shared.drawShape }
        set { writableShared().drawShape = newValue }
    }

    var drawCanvas: CanvasDrawer? {
        get { shared.drawCanvas }
        set { writableShared().drawCanvas = newValue }
    }

    var reportGeometry: (@MainActor (Int, ViewArgument) -> Void)? {
        get { shared.reportGeometry }
        set { writableShared().reportGeometry = newValue }
    }

    var stopForLayout: (@MainActor (TrapReason) -> Void)? {
        get { shared.stopForLayout }
        set { writableShared().stopForLayout = newValue }
    }

    var recordsLayoutStops: Bool {
        get { shared.recordsLayoutStops }
        set { writableShared().recordsLayoutStops = newValue }
    }

    var loadedImage: Image? {
        get { loadedImageBox?.image }
        set { loadedImageBox = newValue.map(LoadedImageBox.init) }
    }

    var lazyRows: LazyRowHandlers? {
        get { shared.lazyRows }
        set { writableShared().lazyRows = newValue }
    }

    var lazyRetry: LazyRowRetry? {
        get { shared.lazyRetry }
        set { writableShared().lazyRetry = newValue }
    }

    var lazyDeliveries: LazyRowDeliveries? {
        get { shared.lazyDeliveries }
        set { writableShared().lazyDeliveries = newValue }
    }

    var lazyRowUnavailable: @MainActor () -> Void {
        get { shared.lazyRowUnavailable }
        set { writableShared().lazyRowUnavailable = newValue }
    }

    var lazyRowNeedsABatch: @MainActor () -> Void {
        get { shared.lazyRowNeedsABatch }
        set { writableShared().lazyRowNeedsABatch = newValue }
    }

    @MainActor @inline(never)
    func control(_ view: AnyView, _ node: ViewNode) -> AnyView {
        guard let decorateControl, let identity = node.controlIdentity else { return view }
        return decorateControl(view, identity)
    }

    @MainActor @inline(never)
    func control<V: View, S: ViewSink>(_ view: V, _ node: ViewNode, _ sink: S) -> S.Result {
        guard let decorateControl, let identity = node.controlIdentity else { return sink.take(view) }
        return sink.takeErased(decorateControl(AnyView(view), identity))
    }

    @MainActor
    func performAll(_ actions: [Int]) {
        guard let performInOrder else {
            actions.forEach(perform)
            return
        }
        performInOrder(actions)
    }

    @MainActor
    func performSelection(_ action: Int) {
        if let model = owner as? ProgramModel {
            model.performAfterThisUpdate(action)
            return
        }
        perform(action)
    }

    @MainActor
    func performSelectionAll(_ actions: [Int]) {
        if let model = owner as? ProgramModel {
            model.performAfterThisUpdate(contentsOf: actions)
            return
        }
        performAll(actions)
    }

    @MainActor
    func decorate(_ view: AnyView, _ identity: ControlIdentity) -> AnyView {
        decorateControl?(view, identity) ?? view
    }

    func boolBinding(_ node: ViewNode, _ index: Int) -> Binding<Bool>? {
        guard let (id, value) = node.boolBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .bool(let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .bool(newValue)) } }
        )
    }

    func stringBinding(_ node: ViewNode, _ index: Int) -> Binding<String>? {
        guard let (id, value) = node.stringBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .string(let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .string(newValue)) } }
        )
    }

    func intBinding(_ node: ViewNode, _ index: Int) -> Binding<Int>? {
        guard let (id, value) = node.intBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .int(let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .int(newValue)) } }
        )
    }

    func dateBinding(_ node: ViewNode, _ index: Int) -> Binding<Date>? {
        guard let (id, value) = node.doubleBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .double(let pending)? = pendingValue(id) { return Date(timeIntervalSinceReferenceDate: pending) }
                    return Date(timeIntervalSinceReferenceDate: value)
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .double(newValue.timeIntervalSinceReferenceDate)) } }
        )
    }

    func doubleBinding(_ node: ViewNode, _ index: Int) -> Binding<Double>? {
        guard let (id, value) = node.doubleBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .double(let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .double(newValue)) } }
        )
    }

    func optionalIntBinding(_ node: ViewNode, _ index: Int) -> Binding<Int?>? {
        guard let (id, value) = node.optionalIntBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .optionalIntBinding(_, let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .optionalIntBinding(id, newValue)) } }
        )
    }

    func optionalDoubleBinding(_ node: ViewNode, _ index: Int) -> Binding<Double?>? {
        guard let (id, value) = node.optionalDoubleBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    if case .optionalDoubleBinding(_, let pending)? = pendingValue(id) { return pending }
                    return value
                }
            },
            set: { newValue in MainActor.assumeIsolated { write(id, .optionalDoubleBinding(id, newValue)) } }
        )
    }

    func optionalDateBinding(_ node: ViewNode, _ index: Int) -> Binding<Date?>? {
        guard let (id, value) = node.optionalDoubleBinding(index) else { return nil }
        let write = write
        let pendingValue = pendingValue
        return Binding(
            get: {
                MainActor.assumeIsolated {
                    let seconds: Double?
                    if case .optionalDoubleBinding(_, let pending)? = pendingValue(id) {
                        seconds = pending
                    } else {
                        seconds = value
                    }
                    return seconds.map { Date(timeIntervalSinceReferenceDate: $0) }
                }
            },
            set: { newValue in
                MainActor.assumeIsolated {
                    write(id, .optionalDoubleBinding(id, newValue?.timeIntervalSinceReferenceDate))
                }
            }
        )
    }

    static func == (lhs: RenderContext, rhs: RenderContext) -> Bool {
        let sameShared = lhs.shared === rhs.shared
            || (lhs.shared.owner === rhs.shared.owner
                && lhs.shared.design == rhs.shared.design
                && lhs.shared.packageResources == rhs.shared.packageResources
                && lhs.shared.displayScale == rhs.shared.displayScale
                && lhs.shared.showsNavigationBars == rhs.shared.showsNavigationBars
                && lhs.shared.isInlineCard == rhs.shared.isInlineCard
                && lhs.shared.erasesEachNode == rhs.shared.erasesEachNode
                && lhs.shared.typesChildren == rhs.shared.typesChildren
                && lhs.shared.usesNativeChrome == rhs.shared.usesNativeChrome)
        return sameShared
            && lhs.epoch == rhs.epoch
            && lhs.commitKey == rhs.commitKey
            && lhs.ownsNavigationStack == rhs.ownsNavigationStack
            && lhs.insideNestedNativeScreen == rhs.insideNestedNativeScreen
            && lhs.ownsPresentation == rhs.ownsPresentation
            && lhs.loadedImageID == rhs.loadedImageID
    }

    func font(_ name: String) -> Font? {
        design.font(name)
    }

    func color(_ name: String) -> Color? {
        design.color(name)
    }
}

public struct InterpretedView: View {
    let node: ViewNode
    let tokens: RenderContext
    var openURL: OpenURLAction?
    @Environment(\.displayScale) private var displayScale

    public init(
        node: ViewNode,
        tokens: DesignTokens = DesignTokens(),
        perform: @escaping @MainActor (Int) -> Void = { _ in },
        performGesture: @escaping @MainActor (Int, GesturePayload) -> Void = { _, _ in },
        performListEdit: @escaping @MainActor (ListEdit) -> Void = { _ in },
        write: @escaping @MainActor (Int, ViewArgument) -> Void = { _, _ in },
        pendingValue: @escaping @MainActor (Int) -> ViewArgument? = { _ in nil },
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)? = nil,
        showsNavigationBars: Bool = true,
        cardSizing: ProgramCardSizing = .intrinsic,
        bridgeShape: BridgeShape = .processDefault,
        typedChainLedger: TypedChainLedger? = nil,
        drawShape: (@MainActor (Int, Int, CGRect) -> [Double])? = nil,
        drawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)? = nil,
        reportGeometry: (@MainActor (Int, ViewArgument) -> Void)? = nil,
        recordLayoutStop: (@MainActor (TrapReason) -> Void)? = nil,
        lazyRows: LazyRowHandlers? = nil,
        packageResources: PackageResourceSet = .none
    ) {
        self.init(
            node: node,
            owner: RenderOwner(),
            tokens: tokens,
            perform: perform,
            performGesture: performGesture,
            performListEdit: performListEdit,
            write: write,
            pendingValue: pendingValue,
            decorateControl: decorateControl,
            showsNavigationBars: showsNavigationBars,
            isInlineCard: cardSizing == .inlineCard,
            bridgeShape: bridgeShape,
            typedChainLedger: typedChainLedger,
            drawShape: drawShape,
            drawCanvas: drawCanvas,
            reportGeometry: reportGeometry,
            stopForLayout: recordLayoutStop,
            recordsLayoutStops: recordLayoutStop != nil,
            lazyRows: lazyRows
        )
        self.tokens.shared.packageResources = packageResources
    }

    init(
        node: ViewNode,
        owner: AnyObject,
        epoch: Int = 0,
        tokens: DesignTokens,
        perform: @escaping @MainActor (Int) -> Void,
        performGesture: @escaping @MainActor (Int, GesturePayload) -> Void = { _, _ in },
        performInOrder: (@MainActor ([Int]) -> Void)? = nil,
        performUnattended: (@MainActor (Int) -> Void)? = nil,
        performAfterThisUpdate: (@MainActor (Int) -> Void)? = nil,
        performObserver: (@MainActor (Int) -> Void)? = nil,
        performSystemAction: (@MainActor (Int) -> Void)? = nil,
        performListEdit: @escaping @MainActor (ListEdit) -> Void,
        write: @escaping @MainActor (Int, ViewArgument) -> Void,
        writeThenPerform: (@MainActor (Int, ViewArgument, Int, Bool) -> Void)? = nil,
        pendingValue: @escaping @MainActor (Int) -> ViewArgument?,
        startTask: (@MainActor (Int) async -> Void)? = nil,
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)?,
        showsNavigationBars: Bool = true,
        isInlineCard: Bool = false,
        bridgeShape: BridgeShape = .processDefault,
        typedChainLedger: TypedChainLedger? = nil,
        chrome: ProgramChrome = .contained,
        nativeNavigation: NativeNavigationRegistry? = nil,
        presentationGate: PresentationGate? = nil,
        openURL: OpenURLAction? = nil,
        loadImage: (@MainActor (String) async -> LoadedImage?)? = nil,
        drawShape: (@MainActor (Int, Int, CGRect) -> [Double])? = nil,
        drawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)? = nil,
        reportGeometry: (@MainActor (Int, ViewArgument) -> Void)? = nil,
        stopForLayout: (@MainActor (TrapReason) -> Void)? = nil,
        recordsLayoutStops: Bool = false,
        lazyRows: LazyRowHandlers? = nil,
        lazyRetry: LazyRowRetry? = nil,
        lazyDeliveries: LazyRowDeliveries? = nil,
        lazyRowUnavailable: (@MainActor () -> Void)? = nil,
        lazyRowNeedsABatch: (@MainActor () -> Void)? = nil
    ) {
        self.node = node
        self.openURL = openURL
        let unattended = performUnattended ?? perform
        let shared = RenderShared(
            design: tokens,
            owner: owner,
            perform: perform,
            performGesture: performGesture,
            performInOrder: performInOrder,
            performUnattended: unattended,
            performAfterThisUpdate: performAfterThisUpdate ?? unattended,
            performObserver: performObserver ?? unattended,
            performSystemAction: performSystemAction ?? perform,
            performListEdit: performListEdit,
            write: write,
            writeThenPerform: writeThenPerform,
            pendingValue: pendingValue,
            startTask: startTask ?? { _ in },
            decorateControl: decorateControl,
            showsNavigationBars: showsNavigationBars,
            isInlineCard: isInlineCard,
            erasesEachNode: bridgeShape == .erased,
            typesChildren: bridgeShape == .typedChildren,
            typedChainLedger: typedChainLedger,
            usesNativeChrome: chrome.drawsNatively,
            nativeNavigation: nativeNavigation,
            presentationGate: presentationGate,
            sandboxOpenURL: openURL,
            loadImage: loadImage,
            drawShape: drawShape.map(ShapeDrawer.init),
            drawCanvas: drawCanvas.map(CanvasDrawer.init),
            reportGeometry: reportGeometry,
            stopForLayout: stopForLayout,
            recordsLayoutStops: recordsLayoutStops,
            lazyRows: lazyRows,
            lazyRetry: lazyRetry,
            lazyDeliveries: lazyDeliveries,
            lazyRowUnavailable: lazyRowUnavailable ?? {},
            lazyRowNeedsABatch: lazyRowNeedsABatch ?? {}
        )
        self.tokens = RenderContext(shared: shared, epoch: epoch)
    }

    init(node: ViewNode, tokens: RenderContext, openURL: OpenURLAction?) {
        self.node = node
        self.tokens = tokens
        self.openURL = openURL
    }

    public var body: some View {
        SandboxedContent(openURL: openURL) { NodeView(node: node, tokens: scaledTokens) }
    }

    private var scaledTokens: RenderContext {
        guard !tokens.packageResources.modules.isEmpty, tokens.displayScale != displayScale else { return tokens }
        var scaled = tokens
        scaled.displayScale = displayScale
        return scaled
    }
}

public let geometryFlushInterval = Duration.seconds(1) / 120

private extension Duration {
    var timeInterval: TimeInterval {
        Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}

@MainActor
public final class ProgramModel: ObservableObject {
    private static var nextSerial = 1
    public private(set) var node: ViewNode?
    private(set) var displayedNode: ViewNode?
    let lazyDeliveries: LazyRowDeliveries
    public var lazyRowSiteCount: Int { lazyDeliveries.siteCount }
    public private(set) var epoch = 0
    @Published public private(set) var failure: ProgramFailure?
    public private(set) var openURLRequests: [URL] = []
    public private(set) var isIdle = true
    public let chrome: ProgramChrome
    let nativeNavigation = NativeNavigationRegistry()
    private let takeNativeDismissRequests: @MainActor () -> [Int]
    private var dismissalsAfterThisUpdate: [DismissAction] = []
    private let updateMode: UpdateMode
    public let serial: Int
    private var displays: [WeakDisplay] = []
    private let countLiveTasks: @MainActor () -> Int
    private let readFailure: @MainActor () -> ProgramFailure?
    let loadImage: @MainActor (String) async -> LoadedImage?
    private let hostDrawShape: (@MainActor (Int, Int, CGRect) -> [Double])?
    private let hostDrawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)?
    private var isShapeFailureNoticeScheduled = false
    private var geometryReports: [Int: ViewArgument] = [:]
    private var isGeometryFlushScheduled = false
    private var unattendedAfterThisUpdate: [Int] = []
    private var recentGeometryReports: [[Int: ViewArgument]] = []
    private var repeatedGeometryReports = 0
    private var isFlushingGeometry = false
    private var lastGeometryFlush: ContinuousClock.Instant?
    let lazyRows: LazyRowHandlers?
    let lazyRetry = LazyRowRetry()
    private var isLazyRenderPending = false
    private(set) lazy var shapeDrawer: ShapeDrawer? = {
        guard hostDrawShape != nil else { return nil }
        return ShapeDrawer { [weak self] action, fingerprint, rect in
            self?.drawNoticingFailure(action, fingerprint, rect) ?? []
        }
    }()

    private(set) lazy var canvasDrawer: CanvasDrawer? = {
        guard hostDrawCanvas != nil else { return nil }
        return CanvasDrawer { [weak self] action, fingerprint, size in
            self?.drawCanvasNoticingFailure(action, fingerprint, size) ?? CanvasDrawing()
        }
    }()

    private func drawNoticingFailure(_ action: Int, _ fingerprint: Int, _ rect: CGRect) -> [Double] {
        guard let hostDrawShape else { return [] }
        let numbers = hostDrawShape(action, fingerprint, rect)
        noticeFailureAfterDrawing()
        return numbers
    }

    private func drawCanvasNoticingFailure(_ action: Int, _ fingerprint: Int, _ size: CGSize) -> CanvasDrawing {
        guard let hostDrawCanvas else { return CanvasDrawing() }
        let drawing = hostDrawCanvas(action, fingerprint, size)
        noticeFailureAfterDrawing()
        return drawing
    }
    private var taskContinuations: [Int: CheckedContinuation<Void, Never>] = [:]
    private var nextTaskToken = 0
    private var pendingEvents: [ProgramEvent] = []
    private var pendingWrites: [Int: (value: ViewArgument, sequence: Int)] = [:]
    private var writeSequence = 0
    private var isDraining = false
    private var bridgeFailure: ProgramFailure?
    private var pendingUpdate: PendingUpdate?
    private var nextUpdateSerial = 0
    private var servedUpdate: ServedUpdate?
    private var unpublishedUpdate: (rendered: RenderedUpdate, update: PendingUpdate)?
    private var isRunningABatch = false
    private var isRenderInFlight = false
    private var isRenderDue = false
    private var wasPassRefused = false
    private var isRenderFallbackArmed = false
    private var isDisplayBehindTheTree = false
    public private(set) var updatesRenderedInAPass = 0
    public private(set) var updatesRenderedOutsideAPass = 0
    public private(set) var updatesFinishedInSlices = 0
    #if DEBUG
    public private(set) var slotRootTypeChanges: [String] = []

    func noteSlotRootTypeChange(_ change: String) {
        slotRootTypeChanges.append(change)
    }

    public private(set) var lazyRowSlotBodies = 0

    func noteLazyRowSlotBody() {
        lazyRowSlotBodies += 1
    }

    public private(set) var lazyRowSiteBodies: [Int: Int] = [:]

    func noteLazyRowSiteBody(_ site: Int) {
        lazyRowSiteBodies[site, default: 0] += 1
    }
    #endif
    lazy var presentationGate = PresentationGate { [weak self] failure in self?.stop(with: failure) }
    public package(set) var packageResources = PackageResourceSet.none

    public convenience init(
        node: ViewNode?,
        handle: @escaping @MainActor ([ProgramEvent]) async -> ViewNode?,
        publication: @escaping @MainActor () -> Publication = { .plain },
        liveTasks: @escaping @MainActor () -> Int = { 0 },
        failure: @escaping @MainActor () -> ProgramFailure? = { nil },
        loadImage: @escaping @MainActor (String) async -> LoadedImage? = { _ in nil },
        drawShape: (@MainActor (Int, Int, CGRect) -> [Double])? = nil,
        drawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)? = nil,
        lazyRows: LazyRowHandlers? = nil
    ) {
        self.init(
            node: node, mode: .eachBatch(handle: handle, publication: publication), liveTasks: liveTasks, failure: failure,
            loadImage: loadImage, drawShape: drawShape, drawCanvas: drawCanvas, lazyRows: lazyRows, chrome: .contained, nativeDismissRequests: { [] }
        )
    }

    public convenience init(
        node: ViewNode?,
        updates: ProgramUpdates,
        liveTasks: @escaping @MainActor () -> Int = { 0 },
        failure: @escaping @MainActor () -> ProgramFailure? = { nil },
        loadImage: @escaping @MainActor (String) async -> LoadedImage? = { _ in nil },
        drawShape: (@MainActor (Int, Int, CGRect) -> [Double])? = nil,
        drawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)? = nil,
        lazyRows: LazyRowHandlers? = nil
    ) {
        self.init(
            node: node, mode: .oncePerPass(updates), liveTasks: liveTasks, failure: failure,
            loadImage: loadImage, drawShape: drawShape, drawCanvas: drawCanvas, lazyRows: lazyRows, chrome: updates.chrome, nativeDismissRequests: updates.takeNativeDismissRequests
        )
    }

    private init(
        node: ViewNode?,
        mode: UpdateMode,
        liveTasks: @escaping @MainActor () -> Int,
        failure: @escaping @MainActor () -> ProgramFailure?,
        loadImage: @escaping @MainActor (String) async -> LoadedImage?,
        drawShape: (@MainActor (Int, Int, CGRect) -> [Double])?,
        drawCanvas: (@MainActor (Int, Int, CGSize) -> CanvasDrawing)?,
        lazyRows: LazyRowHandlers?,
        chrome: ProgramChrome,
        nativeDismissRequests: @escaping @MainActor () -> [Int]
    ) {
        self.chrome = chrome
        takeNativeDismissRequests = nativeDismissRequests
        self.lazyRows = lazyRows
        let deliveries = LazyRowDeliveries(owner: lazyRows?.owner)
        lazyDeliveries = deliveries
        displayedNode = node.map { deliveries.display($0) }
        self.node = node
        self.loadImage = loadImage
        hostDrawShape = drawShape
        hostDrawCanvas = drawCanvas
        updateMode = mode
        serial = ProgramModel.nextSerial
        ProgramModel.nextSerial += 1
        countLiveTasks = liveTasks
        readFailure = failure
        self.failure = failure()
    }

    private func stop(with failure: ProgramFailure) {
        bridgeFailure = failure
        pendingEvents = []
        pendingUpdate = nil
        unpublishedUpdate = nil
        self.failure = readFailure() ?? failure
        finishAllTasks()
    }

    func lazyRowUnavailable() {
        noticeFailureAfterDrawing()
    }

    func lazyRowNeedsABatch() {
        guard !isLazyRenderPending, bridgeFailure == nil, failure == nil else { return }
        isLazyRenderPending = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isLazyRenderPending = false
            self.enqueue(.renderLazyRows)
        }
    }

    func stopForLayout(_ reason: TrapReason) {
        guard bridgeFailure == nil, failure == nil else { return }
        stop(with: ProgramFailure(reason: reason, line: 0, column: 0, message: reason.message))
    }

    public var hasStoppedForTheBridge: Bool {
        bridgeFailure != nil
    }

    public var hasPendingGeometry: Bool {
        isGeometryFlushScheduled
    }

    func reportGeometry(_ binding: Int, _ value: ViewArgument) {
        guard bridgeFailure == nil, failure == nil else { return }
        geometryReports[binding] = value
        guard !isGeometryFlushScheduled else { return }
        isGeometryFlushScheduled = true
        let wait = timeUntilNextGeometryFlush()
        guard wait > .zero else {
            DispatchQueue.main.async { [weak self] in
                self?.flushGeometry()
            }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + wait.timeInterval) { [weak self] in
            self?.flushGeometry()
        }
    }

    private func timeUntilNextGeometryFlush() -> Duration {
        guard let lastGeometryFlush else { return .zero }
        return geometryFlushInterval - lastGeometryFlush.duration(to: .now)
    }

    private func flushGeometry() {
        isGeometryFlushScheduled = false
        lastGeometryFlush = .now
        let reports = geometryReports
        geometryReports = [:]
        guard !reports.isEmpty, bridgeFailure == nil, admitsGeometryRebuild(reports) else { return }
        isFlushingGeometry = true
        defer { isFlushingGeometry = false }
        for (binding, value) in reports.sorted(by: { $0.key < $1.key }) {
            noteWrite(binding, value)
            enqueue(.write(binding, value))
        }
    }

    private func admitsGeometryRebuild(_ reports: [Int: ViewArgument]) -> Bool {
        repeatedGeometryReports = recentGeometryReports.contains(reports) ? repeatedGeometryReports + 1 : 0
        recentGeometryReports.append(reports)
        if recentGeometryReports.count > geometryReportHistory {
            recentGeometryReports.removeFirst()
        }
        guard repeatedGeometryReports < maximumRepeatedGeometryReports else {
            stop(with: ProgramFailure(reason: .geometryDidNotSettle, line: 0, column: 0, message: TrapReason.geometryDidNotSettle.message))
            return false
        }
        return true
    }

    private func forgetGeometryHistory() {
        guard !isFlushingGeometry, !recentGeometryReports.isEmpty else { return }
        recentGeometryReports = []
        repeatedGeometryReports = 0
    }

    private func noticeFailureAfterDrawing() {
        guard failure == nil, !isShapeFailureNoticeScheduled, readFailure() != nil else { return }
        isShapeFailureNoticeScheduled = true
        DispatchQueue.main.async { [weak self] in
            self?.stopAfterDrawingFailed()
        }
    }

    private func stopAfterDrawingFailed() {
        isShapeFailureNoticeScheduled = false
        guard failure == nil, let current = readFailure() else { return }
        pendingEvents = []
        failure = current
        finishAllTasks()
    }

    private func refreshFailure() {
        let current = readFailure() ?? bridgeFailure
        if current != failure {
            failure = current
        }
    }

    public var hasLiveTasks: Bool {
        countLiveTasks() > 0 || !taskContinuations.isEmpty
    }

    public var isSettled: Bool {
        isIdle && pendingUpdate == nil && unpublishedUpdate == nil && !isRenderInFlight && countLiveTasks() == 0 && !isGeometryFlushScheduled && !lazyRetry.isScheduled && !isLazyRenderPending && unattendedAfterThisUpdate.isEmpty
    }

    public func runTask(_ action: Int) async {
        guard bridgeFailure == nil else { return }
        nextTaskToken += 1
        let token = nextTaskToken
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                taskContinuations[token] = continuation
                startTaskInThisJob(action: action, token: token)
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.cancelTask(token)
            }
        }
    }

    private func startTaskInThisJob(action: Int, token: Int) {
        pendingEvents.append(.startTask(action: action, token: token))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    private func cancelTask(_ token: Int) {
        guard taskContinuations[token] != nil else { return }
        enqueue(.cancelTask(token: token))
    }

    public static let maximumRecordedOpenURLRequests = 64

    var hostOpenURL: (@MainActor (URL) -> Void)?

    lazy var sandboxOpenURL: OpenURLAction = makeDiscardingOpenURL { [weak self] url in
        self?.recordOpenURLRequest(url)
        self?.hostOpenURL?(url)
    }

    func recordOpenURLRequest(_ url: URL) {
        guard openURLRequests.count < Self.maximumRecordedOpenURLRequests else { return }
        openURLRequests.append(url)
    }

    public func finishTask(_ token: Int) {
        taskContinuations.removeValue(forKey: token)?.resume()
    }

    public func deliver(_ event: ProgramEvent) {
        forgetGeometryHistory()
        enqueue(event)
    }

    public func finishAllTasks() {
        let pending = taskContinuations
        taskContinuations = [:]
        for continuation in pending.values {
            continuation.resume()
        }
    }

    public func perform(_ action: Int) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.action(action))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func performSystemAction(_ action: Int) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.systemAction(action))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func perform(contentsOf actions: [Int]) {
        guard !actions.isEmpty, bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.actionGroup(actions))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func performGesture(_ action: Int, payload: GesturePayload) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.gestureAction(action: action, payload: payload))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func perform(listEdit: ListEdit) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.listEdit(listEdit))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func performUnattendedAfterThisUpdate(_ action: Int) {
        guard bridgeFailure == nil else { return }
        unattendedAfterThisUpdate.append(action)
        isIdle = false
        guard !isDraining else { return }
        Task { await drain() }
    }

    public func performAfterThisUpdate(_ action: Int) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.action(action))
        isIdle = false
        guard !isDraining else { return }
        Task { await drain() }
    }

    public func performAfterThisUpdate(contentsOf actions: [Int]) {
        guard !actions.isEmpty, bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.actionGroup(actions))
        isIdle = false
        guard !isDraining else { return }
        Task { await drain() }
    }

    public func performObserver(_ action: Int) {
        guard bridgeFailure == nil else { return }
        forgetGeometryHistory()
        pendingEvents.append(.unattendedAction(action))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    private func releaseUnattendedAfterThisUpdate() {
        pendingEvents += unattendedAfterThisUpdate.map { .unattendedAction($0) }
        unattendedAfterThisUpdate = []
    }

    public func performUnattended(_ action: Int) {
        guard bridgeFailure == nil else { return }
        releaseUnattendedAfterThisUpdate()
        forgetGeometryHistory()
        pendingEvents.append(.unattendedAction(action))
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    public func write(_ binding: Int, _ value: ViewArgument) {
        noteWrite(binding, value)
        handleNow([.write(binding, value)])
    }

    public func write(_ binding: Int, _ value: ViewArgument, thenPerforming action: Int) {
        noteWrite(binding, value)
        handleNow([.write(binding, value), .bindingCommit(action)])
    }

    public func write(_ binding: Int, _ value: ViewArgument, committing action: Int, first commitsFirst: Bool) {
        guard commitsFirst else { return write(binding, value, thenPerforming: action) }
        guard bridgeFailure == nil else { return }
        noteWrite(binding, value)
        handleNow([.bindingCommit(action), .write(binding, value)])
    }

    private func noteWrite(_ binding: Int, _ value: ViewArgument) {
        forgetGeometryHistory()
        writeSequence += 1
        pendingWrites[binding] = (value, writeSequence)
    }

    private func handleNow(_ events: [ProgramEvent]) {
        guard bridgeFailure == nil else { return }
        pendingEvents += events
        isIdle = false
        guard !isDraining else { return }
        drainStartingNow()
    }

    func attach(_ display: TreeDisplay) {
        displays.removeAll { $0.display == nil }
        guard !displays.contains(where: { $0.display === display }) else { return }
        displays.append(WeakDisplay(display: display))
    }

    private func showDisplayedNode() {
        nativeNavigation.refresh(from: displayedNode, announcing: true)
        let tree = DisplayedTree(owner: serial, node: displayedNode)
        for entry in displays {
            entry.display?.show?(tree)
        }
    }

    private func publish(_ updated: ViewNode) {
        guard let node else {
            objectWillChange.send()
            displayedNode = lazyDeliveries.display(updated)
            node = updated
            isDisplayBehindTheTree = false
            showDisplayedNode()
            return
        }
        let (shared, isUnchanged) = updated.sharingUnchangedParts(of: node)
        if !isUnchanged || isDisplayBehindTheTree {
            objectWillChange.send()
            displayedNode = lazyDeliveries.display(shared)
            self.node = shared
            isDisplayBehindTheTree = false
            showDisplayedNode()
        }
    }

    private func publish(_ updated: ViewNode, in transaction: BatchTransaction) {
        inTransaction(transaction) {
            publish(updated)
        }
    }

    private static let animationContext = RenderContext(
        design: DesignTokens(),
        owner: RenderOwner(),
        perform: { _ in },
        write: { _, _ in }
    )

    private func inTransaction(_ transaction: BatchTransaction, _ body: () -> Void) {
        guard case .animation(let node) = transaction else {
            body()
            return
        }
        let animation = node.flatMap { valueArgument_Animation(.view($0), Self.animationContext) }
        withAnimation(animation, body)
    }

    private func isStale(_ binding: Int, written: ViewArgument, before previous: ViewNode?) -> Bool {
        guard let bound = node?.boundValue(binding), bound != written else { return false }
        return previous?.boundValue(binding) == bound
    }

    private func settleWrites(through sequence: Int, before previous: ViewNode?, announcing: Bool) {
        let settled = pendingWrites.filter { $0.value.sequence <= sequence }
        pendingWrites = pendingWrites.filter { $0.value.sequence > sequence }
        guard settled.contains(where: { isStale($0.key, written: $0.value.value, before: previous) }) else { return }
        if announcing {
            objectWillChange.send()
        }
        epoch += 1
    }

    private var treeBeforeAnUpdate: ViewNode? {
        pendingWrites.isEmpty ? node : node.map { lazyRows?.splice($0) ?? $0 }
    }

    public func pendingValue(_ binding: Int) -> ViewArgument? {
        pendingWrites[binding]?.value
    }

    private func enqueue(_ event: ProgramEvent) {
        guard bridgeFailure == nil else { return }
        pendingEvents.append(event)
        guard isIdle else { return }
        isIdle = false
        Task { await drain() }
    }

    private func drainStartingNow() {
        Task.immediate { await self.drain() }
    }

    private func drain() async {
        switch updateMode {
        case .eachBatch(let handle, let publication):
            await drainRenderingEachBatch(handle, publication)
        case .oncePerPass(let updates):
            await drainRenderingOncePerPass(updates)
        }
    }

    private func drainRenderingEachBatch(_ handle: @MainActor ([ProgramEvent]) async -> ViewNode?, _ takePublication: @MainActor () -> Publication) async {
        guard !isDraining else { return }
        isDraining = true
        defer { isDraining = false }
        while !pendingEvents.isEmpty || !unattendedAfterThisUpdate.isEmpty {
            if pendingEvents.isEmpty {
                releaseUnattendedAfterThisUpdate()
            }
            let batch = pendingEvents
            let lastSequenceInBatch = writeSequence
            pendingEvents = []
            let previous = treeBeforeAnUpdate
            let updated = await handle(batch)
            let publication = takePublication()
            if let updated {
                for step in publication.steps {
                    publish(step.node, in: step.transaction)
                }
                publish(updated, in: publication.transaction)
            } else {
                finishAllTasks()
            }
            collectNativeDismissals()
            dismissNativeScreens()
            settleWrites(through: lastSequenceInBatch, before: previous, announcing: true)
            if lazyRows?.takeDeferredDuringABatch() == true {
                lazyRetry.bumpNextTurn()
            }
            refreshFailure()
        }
        isIdle = true
    }

    private func drainRenderingOncePerPass(_ updates: ProgramUpdates) async {
        guard !isDraining else { return }
        isDraining = true
        defer { isDraining = false }
        while true {
            if let unpublished = unpublishedUpdate {
                unpublishedUpdate = nil
                publishRendered(unpublished.rendered, of: unpublished.update)
                continue
            }
            if pendingUpdate != nil, rendersBeforeTheNextBatch {
                await renderOutsideAPass(updates)
                continue
            }
            guard !pendingEvents.isEmpty || !unattendedAfterThisUpdate.isEmpty else { break }
            if pendingEvents.isEmpty {
                releaseUnattendedAfterThisUpdate()
            }
            await runBatch(updates)
            collectNativeDismissals()
            if pendingUpdate == nil {
                dismissNativeScreens()
            }
        }
        dismissNativeScreens()
        refreshFailure()
        if pendingUpdate != nil {
            requestPassesAgainIfRefused()
            armRenderFallback()
        }
        isIdle = true
    }

    private var rendersBeforeTheNextBatch: Bool {
        if isRenderDue || !hasLiveDisplay || pendingUpdate?.isMisannounced == true {
            return true
        }
        guard let next = pendingEvents.first else { return false }
        if next.isUnattended || next.isPartOfABindingWrite {
            return wasPassRefused && next.comesFromTheProgramsOwnWait
        }
        return pendingUpdate?.holdsOnlyBindingWrites != true
    }

    private var hasLiveDisplay: Bool {
        displays.contains { $0.display?.show != nil }
    }

    private func runBatch(_ updates: ProgramUpdates) async {
        let batch = takeBatch()
        let lastSequenceInBatch = writeSequence
        let previous = pendingUpdate?.previous ?? treeBeforeAnUpdate
        isRunningABatch = true
        let result = await updates.run(batch)
        isRunningABatch = false
        switch result {
        case .changed(let groups):
            if batch.contains(where: { !($0.isUnattended || $0.isPartOfABindingWrite) }) {
                isRenderDue = true
            }
            noteChangedBatch(groups, through: lastSequenceInBatch, before: previous)
            if !batch.allSatisfy(\.isPartOfABindingWrite) {
                pendingUpdate?.holdsOnlyBindingWrites = false
            }
        case .unchanged:
            if pendingUpdate == nil {
                settleWrites(through: lastSequenceInBatch, before: previous, announcing: true)
            } else {
                pendingUpdate?.lastSequence = lastSequenceInBatch
            }
        case .busy:
            pendingEvents.insert(contentsOf: batch, at: 0)
            if pendingUpdate != nil {
                isRenderDue = true
            }
            await Task.yield()
        case .stopped:
            closePendingUpdate()
            settleWrites(through: lastSequenceInBatch, before: previous, announcing: true)
            finishAllTasks()
        }
        retryRowsDeferredWhileHandling()
        refreshFailure()
    }

    private func collectNativeDismissals() {
        let requested = takeNativeDismissRequests()
        guard !requested.isEmpty else { return }
        dismissalsAfterThisUpdate += requested.compactMap { nativeNavigation.dismissal(for: $0) }
    }

    private func dismissNativeScreens() {
        guard !dismissalsAfterThisUpdate.isEmpty else { return }
        let dismissals = dismissalsAfterThisUpdate
        dismissalsAfterThisUpdate = []
        for dismiss in dismissals {
            dismiss()
        }
    }

    private func retryRowsDeferredWhileHandling() {
        if lazyRows?.takeDeferredDuringABatch() == true {
            lazyRetry.bumpNextTurn()
        }
    }

    private func takeBatch() -> [ProgramEvent] {
        guard pendingUpdate != nil, let userEvent = pendingEvents.firstIndex(where: { !$0.isUnattended }), userEvent > 0 else {
            defer { pendingEvents = [] }
            return pendingEvents
        }
        let unattended = Array(pendingEvents[..<userEvent])
        pendingEvents.removeFirst(userEvent)
        return unattended
    }

    private func noteChangedBatch(_ groups: [BatchTransaction], through sequence: Int, before previous: ViewNode?) {
        if pendingUpdate == nil {
            nextUpdateSerial += 1
            pendingUpdate = PendingUpdate(serial: nextUpdateSerial, previous: previous)
        }
        guard var update = pendingUpdate else { return }
        update.lastSequence = sequence
        let first = update.announced.count
        if !update.isMisannounced, groups.starts(with: update.announced) {
            update.announced = groups
        } else {
            update.isMisannounced = true
        }
        pendingUpdate = update
        guard hasLiveDisplay, !isRenderDue, !wasPassRefused, !update.isMisannounced else { return }
        requestPasses(for: update, from: first)
        armRenderFallback()
    }

    private func requestPassesAgainIfRefused() {
        guard wasPassRefused, var update = pendingUpdate, hasLiveDisplay, !update.isMisannounced else { return }
        wasPassRefused = false
        update.attempt += 1
        pendingUpdate = update
        requestPasses(for: update, from: 0)
    }

    private func requestPasses(for update: PendingUpdate, from first: Int) {
        for (group, transaction) in update.announced.enumerated().dropFirst(first) {
            let key = UpdateKey(serial: update.serial, attempt: update.attempt, group: group)
            let tree = DisplayedTree(owner: serial, node: displayedNode, update: key)
            inTransaction(transaction) {
                for entry in displays {
                    entry.display?.show?(tree)
                }
            }
        }
    }

    private func armRenderFallback() {
        guard !isRenderFallbackArmed else { return }
        isRenderFallbackArmed = true
        let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, false, CFIndex.max) { [weak self] _, _ in
            MainActor.assumeIsolated {
                self?.renderFallbackObserved()
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
        CFRunLoopWakeUp(CFRunLoopGetMain())
    }

    private func renderFallbackObserved() {
        isRenderFallbackArmed = false
        guard pendingUpdate != nil, !isDraining else { return }
        isRenderDue = true
        wake()
    }

    private func wake() {
        isIdle = false
        guard !isDraining else { return }
        Task { await self.drain() }
    }

    func node(for shown: DisplayedTree, key: UpdateKey) -> ViewNode? {
        if let update = pendingUpdate, update.serial == key.serial, update.attempt == key.attempt {
            renderInAPass()
        }
        if let served = servedUpdate, served.serial == key.serial, served.attempt == key.attempt {
            return serve(group: key.group)
        }
        return key.serial < nextUpdateSerial ? displayedNode : shown.node
    }

    private func renderInAPass() {
        guard case .oncePerPass(let updates) = updateMode, bridgeFailure == nil else { return }
        guard !isRunningABatch, !isRenderInFlight, pendingUpdate?.isMisannounced == false else {
            refuseThePass()
            return
        }
        switch updates.renderInPlace() {
        case .rendered(let rendered):
            acceptRenderedInAPass(rendered)
        case .paused:
            updatesFinishedInSlices += 1
            isRenderInFlight = true
            isRenderDue = true
            wake()
        case .busy:
            refuseThePass()
        case .stopped:
            settlePendingUpdateInAPass()
            finishAllTasks()
            wake()
        case .nothingPending:
            settlePendingUpdateInAPass()
        }
    }

    private func settlePendingUpdateInAPass() {
        guard let update = pendingUpdate else { return }
        closePendingUpdate()
        settleWrites(through: update.lastSequence, before: update.previous, announcing: false)
    }

    private func closePendingUpdate() {
        pendingUpdate = nil
        isRenderDue = false
        wasPassRefused = false
    }

    private func refuseThePass() {
        wasPassRefused = true
        wake()
    }

    private func acceptRenderedInAPass(_ rendered: RenderedUpdate) {
        guard let update = pendingUpdate else { return }
        pendingUpdate = nil
        isRenderDue = false
        wasPassRefused = false
        updatesRenderedInAPass += 1
        guard rendered.transactions == update.announced else {
            unpublishedUpdate = (rendered, update)
            wake()
            return
        }
        var trees: [ViewNode] = []
        var base = node
        for tree in rendered.trees {
            let shared = base.map { tree.sharingUnchangedParts(of: $0).node } ?? tree
            trees.append(shared)
            base = shared
        }
        node = base
        isDisplayBehindTheTree = true
        servedUpdate = ServedUpdate(serial: update.serial, attempt: update.attempt, trees: trees)
        settleWrites(through: update.lastSequence, before: update.previous, announcing: false)
    }

    private func serve(group: Int) -> ViewNode? {
        guard var served = servedUpdate, !served.trees.isEmpty else { return displayedNode }
        let index = max(min(max(group, 0), served.trees.count - 1), served.latest)
        if let shown = served.shown[index] {
            return shown
        }
        let shown = lazyDeliveries.display(served.trees[index], inAPass: true)
        nativeNavigation.refresh(from: shown, announcing: false)
        served.shown[index] = shown
        served.latest = index
        isDisplayBehindTheTree = index < served.trees.count - 1
        servedUpdate = served
        displayedNode = shown
        return shown
    }

    private func renderOutsideAPass(_ updates: ProgramUpdates) async {
        isRenderDue = false
        wasPassRefused = false
        isRenderInFlight = true
        let result = await updates.render()
        isRenderInFlight = false
        retryRowsDeferredWhileHandling()
        guard let update = pendingUpdate else { return }
        switch result {
        case .rendered(let rendered):
            closePendingUpdate()
            updatesRenderedOutsideAPass += 1
            publishRendered(rendered, of: update)
            dismissNativeScreens()
        case .nothingPending:
            closePendingUpdate()
            settleWrites(through: update.lastSequence, before: update.previous, announcing: true)
        case .stopped:
            closePendingUpdate()
            settleWrites(through: update.lastSequence, before: update.previous, announcing: true)
            finishAllTasks()
        case .busy, .paused:
            isRenderDue = true
            await Task.yield()
        }
        refreshFailure()
    }

    private func publishRendered(_ rendered: RenderedUpdate, of update: PendingUpdate) {
        servedUpdate = nil
        for step in rendered.publication.steps {
            publish(step.node, in: step.transaction)
        }
        publish(rendered.node, in: rendered.publication.transaction)
        settleWrites(through: update.lastSequence, before: update.previous, announcing: true)
    }
}

private enum UpdateMode {
    case eachBatch(handle: @MainActor ([ProgramEvent]) async -> ViewNode?, publication: @MainActor () -> Publication)
    case oncePerPass(ProgramUpdates)
}

private struct PendingUpdate {
    let serial: Int
    let previous: ViewNode?
    var announced: [BatchTransaction] = []
    var attempt = 0
    var lastSequence = 0
    var isMisannounced = false
    var holdsOnlyBindingWrites = true

    init(serial: Int, previous: ViewNode?) {
        self.serial = serial
        self.previous = previous
    }
}

private struct ServedUpdate {
    let serial: Int
    let attempt: Int
    let trees: [ViewNode]
    var shown: [ViewNode?]
    var latest = 0

    init(serial: Int, attempt: Int, trees: [ViewNode]) {
        self.serial = serial
        self.attempt = attempt
        self.trees = trees
        shown = Array(repeating: nil, count: trees.count)
    }
}

struct UpdateKey: Equatable {
    let serial: Int
    let attempt: Int
    let group: Int
}

private extension ProgramEvent {
    var comesFromTheProgramsOwnWait: Bool {
        switch self {
        case .resumeTask, .timerTick: true
        default: false
        }
    }
}

public enum FailureNotice {
    case standard
    case hidden
    case custom(@MainActor (ProgramFailure) -> AnyView)
}

struct DisplayedTree {
    let owner: Int
    let node: ViewNode?
    var update: UpdateKey?
}

private struct RenderSharedKey: Equatable {
    let modelSerial: Int
    let tokens: DesignTokens
    let showsNavigationBars: Bool
    let isInlineCard: Bool
    let bridgeShape: BridgeShape
    let ledgerID: ObjectIdentifier?
    let hasControlDecorator: Bool
    let displayScale: CGFloat
}

@MainActor
final class TreeDisplay {
    var show: (@MainActor (DisplayedTree) -> Void)?
    private var cachedKey: RenderSharedKey?
    private var cachedShared: RenderShared?

    func renderShared(
        model: ProgramModel,
        tokens: DesignTokens,
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)?,
        showsNavigationBars: Bool,
        isInlineCard: Bool,
        bridgeShape: BridgeShape,
        typedChainLedger: TypedChainLedger?,
        displayScale: CGFloat
    ) -> RenderShared {
        let key = RenderSharedKey(
            modelSerial: model.serial,
            tokens: tokens,
            showsNavigationBars: showsNavigationBars,
            isInlineCard: isInlineCard,
            bridgeShape: bridgeShape,
            ledgerID: typedChainLedger.map(ObjectIdentifier.init),
            hasControlDecorator: decorateControl != nil,
            displayScale: model.packageResources.modules.isEmpty ? 0 : displayScale
        )
        if key == cachedKey, let cachedShared {
            if decorateControl != nil {
                cachedShared.decorateControl = decorateControl
            }
            return cachedShared
        }
        let shared = RenderShared(
            design: tokens,
            owner: model,
            perform: { model.perform($0) },
            performGesture: { model.performGesture($0, payload: $1) },
            performInOrder: { model.perform(contentsOf: $0) },
            performUnattended: { model.performUnattended($0) },
            performAfterThisUpdate: { model.performUnattendedAfterThisUpdate($0) },
            performObserver: { model.performObserver($0) },
            performSystemAction: { model.performSystemAction($0) },
            performListEdit: { model.perform(listEdit: $0) },
            write: { model.write($0, $1) },
            writeThenPerform: { model.write($0, $1, committing: $2, first: $3) },
            pendingValue: { model.pendingValue($0) },
            startTask: { await model.runTask($0) },
            decorateControl: decorateControl,
            showsNavigationBars: showsNavigationBars,
            isInlineCard: isInlineCard,
            erasesEachNode: bridgeShape == .erased,
            typesChildren: bridgeShape == .typedChildren,
            typedChainLedger: typedChainLedger,
            usesNativeChrome: model.chrome.drawsNatively,
            nativeNavigation: model.nativeNavigation,
            presentationGate: model.presentationGate,
            sandboxOpenURL: model.sandboxOpenURL,
            loadImage: model.loadImage,
            drawShape: model.shapeDrawer,
            drawCanvas: model.canvasDrawer,
            reportGeometry: { model.reportGeometry($0, $1) },
            stopForLayout: { model.stopForLayout($0) },
            recordsLayoutStops: false,
            lazyRows: model.lazyRows,
            lazyRetry: model.lazyRetry,
            lazyDeliveries: model.lazyDeliveries,
            lazyRowUnavailable: { model.lazyRowUnavailable() },
            lazyRowNeedsABatch: { model.lazyRowNeedsABatch() }
        )
        shared.packageResources = model.packageResources
        shared.displayScale = displayScale
        cachedKey = key
        cachedShared = shared
        return shared
    }
}

struct WeakDisplay {
    weak var display: TreeDisplay?
}

public enum ProgramCardSizing: Sendable, Equatable {
    case intrinsic
    case inlineCard
}

public struct ProgramView: View {
    @ObservedObject private var model: ProgramModel
    @State private var displayed: DisplayedTree
    @State private var display = TreeDisplay()
    private let tokens: DesignTokens
    private let decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)?
    private let showsNavigationBars: Bool
    private let cardSizing: ProgramCardSizing
    private let bridgeShape: BridgeShape
    private let typedChainLedger: TypedChainLedger?
    private let failureNotice: FailureNotice
    @Environment(\.displayScale) private var displayScale

    public init(
        model: ProgramModel,
        tokens: DesignTokens = DesignTokens(),
        decorateControl: (@MainActor (AnyView, ControlIdentity) -> AnyView)? = nil,
        showsNavigationBars: Bool = true,
        cardSizing: ProgramCardSizing = .intrinsic,
        bridgeShape: BridgeShape = .processDefault,
        typedChainLedger: TypedChainLedger? = nil,
        failureNotice: FailureNotice = .standard,
        openURL: (@MainActor (URL) -> Void)? = nil
    ) {
        model.hostOpenURL = openURL
        self.model = model
        _displayed = State(initialValue: DisplayedTree(owner: model.serial, node: model.displayedNode))
        self.tokens = tokens
        self.decorateControl = decorateControl
        self.showsNavigationBars = showsNavigationBars
        self.cardSizing = cardSizing
        self.bridgeShape = bridgeShape
        self.typedChainLedger = typedChainLedger
        self.failureNotice = failureNotice
    }

    public var body: some View {
        sizedContent.overlay(alignment: .bottom) {
            if let failure = model.failure {
                notice(for: failure)
            }
        }
    }

    @ViewBuilder
    private var sizedContent: some View {
        switch cardSizing {
        case .intrinsic:
            programContent
        case .inlineCard:
            programContent
                .frame(maxWidth: .infinity, alignment: .top)
                .clipped()
        }
    }

    private var shownNode: ViewNode? {
        guard displayed.owner == model.serial else { return model.displayedNode }
        guard let update = displayed.update else { return displayed.node }
        return model.node(for: displayed, key: update)
    }

    @ViewBuilder
    private var programContent: some View {
        let _ = attachDisplay()
        if let node = shownNode {
            let shared = display.renderShared(
                model: model,
                tokens: tokens,
                decorateControl: decorateControl,
                showsNavigationBars: showsNavigationBars,
                isInlineCard: cardSizing == .inlineCard,
                bridgeShape: bridgeShape,
                typedChainLedger: typedChainLedger,
                displayScale: displayScale
            )
            InterpretedView(
                node: node,
                tokens: RenderContext(shared: shared, epoch: model.epoch),
                openURL: model.sandboxOpenURL
            )
            .environment(\.lazyRowRevisions, model.lazyDeliveries.rowRevisions)
            .environment(\.nativeScreenRevisions, model.nativeNavigation.screenRevisions)
        }
    }

    private func attachDisplay() {
        let state = _displayed
        display.show = { shown in state.wrappedValue = shown }
        model.attach(display)
    }

    @ViewBuilder
    private func notice(for failure: ProgramFailure) -> some View {
        switch failureNotice {
        case .standard: StoppedProgramNotice(failure: failure)
        case .hidden: EmptyView()
        case .custom(let make): make(failure)
        }
    }
}

let maximumNoticeCharacters = 160

struct StoppedProgramNotice: View {
    let failure: ProgramFailure

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.octagon.fill")
                .foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "The program stopped")
                    .font(.system(size: 12, weight: .semibold))
                Text(verbatim: noticeText(failure))
                    .font(.system(size: 11))
                    .lineLimit(3)
            }
            .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Color(red: 0.62, green: 0.1, blue: 0.1), in: RoundedRectangle(cornerRadius: 6))
        .padding(8)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("program-failure-notice")
    }
}

func noticeText(_ failure: ProgramFailure) -> String {
    let text = failure.diagnosticText
    guard text.count > maximumNoticeCharacters else { return text }
    return String(text.prefix(maximumNoticeCharacters - 1)) + "…"
}

public struct SandboxedContent<Content: View>: View {
    private let openURL: OpenURLAction
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        openURL = discardingOpenURL
        self.content = content()
    }

    public init(onBlockedLink: @escaping @MainActor (URL) -> Void, @ViewBuilder content: () -> Content) {
        openURL = makeDiscardingOpenURL(reporting: onBlockedLink)
        self.content = content()
    }

    init(openURL: OpenURLAction?, @ViewBuilder content: () -> Content) {
        self.openURL = openURL ?? discardingOpenURL
        self.content = content()
    }

    public var body: some View {
        content.environment(\.openURL, openURL)
    }
}

@MainActor
func makeDiscardingOpenURL(reporting onBlockedLink: @escaping @MainActor (URL) -> Void) -> OpenURLAction {
    OpenURLAction { url in
        onBlockedLink(url)
        return .discarded
    }
}

@MainActor
let discardingOpenURL = makeDiscardingOpenURL(reporting: { _ in })

struct NodeView: View, Equatable {
    let node: ViewNode
    let tokens: RenderContext
    #if DEBUG
    @StateObject private var rootType = SlotRootTypeRecord()
    #endif

    var body: some View {
        #if DEBUG
        renderSlot(node, tokens, SlotRootRecordingSink(record: rootType, tokens: tokens))
        #else
        renderSlot(node, tokens, ErasingSink())
        #endif
    }

    nonisolated static func == (lhs: NodeView, rhs: NodeView) -> Bool {
        lhs.node == rhs.node && lhs.tokens == rhs.tokens
    }
}

private let conditionalAPI = -3
let contentUnavailableSearchAPI = -47
private let forEachAPI = -4

@MainActor @inline(never)
func specialView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    if node.api == pathAPI { return AnyView(enginePath(node, tokens)) }
    if node.api == shapeTransformAPI { return AnyView(engineTransformedShape(node, tokens)) }
    if node.api == styledStrokeAPI { return styledStroke(node, tokens) }
    if node.api == customShapeAPI { return AnyView(engineCustomShape(node, tokens)) }
    if node.api == canvasAPI { return engineCanvas(node, tokens) }
    if node.api == metalShaderAPI { return engineMetalShader(node) }
    if node.api == spatialTapGestureAPI { return engineSpatialTapGesture(node, tokens) }
    if node.api == dragGestureAPI { return engineDragGesture(node, tokens) }
    if node.api == geometryReaderAPI { return engineGeometryReader(node, tokens) }
    if node.api == chartDecorationAPI { return chartDecoration(node, tokens) }
    if node.api == chartScaleDomainViewAPI { return chartScaleDomain(node, tokens) }
    if node.api == chartSelectionViewAPI { return chartSelection(node, tokens) }
    if node.api == axisMarksAPI { return axisMarks(node, tokens) }
    if node.api == scrollReaderViewAPI { return AnyView(ProgramScrollReader(node: node, tokens: tokens)) }
    if node.api == pageIndexStyleViewAPI { return pageIndexStyle(node, tokens) }
    guard node.api == changeObserverAPI else { return AnyView(SpecialView(node: node, tokens: tokens)) }
    var observers: [ViewNode] = []
    var observed = node
    while observed.api == changeObserverAPI {
        observers.append(observed)
        observed = observed.view(0)
    }
    return observing(renderView(observed, tokens), observers[...], tokens)
}

@MainActor
private func observing(_ content: AnyView, _ observers: ArraySlice<ViewNode>, _ tokens: RenderContext) -> AnyView {
    guard let observer = observers.first else { return content }
    let observed = content.onChange(of: observer.int(1) ?? 0, initial: observer.bool(2) ?? false) {
        tokens.performObserver(observer.action(3))
    }
    return observing(AnyView(observed), observers.dropFirst(), tokens)
}

struct SpecialView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if let native = nativeChrome(node, tokens) {
            native
        } else if node.api == forEachAPI {
            ForEach(node.views(0), id: \.elementID) { row in
                ChildViews(nodes: row.views(1), tokens: tokens)
            }
        } else if node.api == lazyRowsViewAPI {
            LazyRowsView(node: node, tokens: tokens)
        } else if node.api == textSelectionAPI {
            TextSelectionModifier(node: node, tokens: tokens)
        } else if node.api == asyncImageAPI {
            ProgramAsyncImage(node: node, tokens: tokens)
        } else if node.api == loadedImageAPI {
            imageLoadedForTheProgram(tokens)
        } else if node.api == customLabelStyleAPI || node.api == customButtonStyleAPI {
            CustomStyleModifier(node: node, tokens: tokens)
        } else if node.api == labelTitlePartAPI || node.api == labelIconPartAPI || node.api == buttonLabelPartAPI {
            StylePart(api: node.api)
        } else if node.api == toolbarBackgroundAPI {
            ToolbarBackgroundModifier(node: node, tokens: tokens)
        } else if node.api == programLinkAPI {
            ProgramLink(node: node, tokens: tokens)
        } else if node.api == colorViewAPI {
            valueArgument_Color(node.argumentValue(0), tokens) ?? Color.clear
        } else if node.api == animationObserverAPI {
            renderView(node.view(0), tokens).animation(valueArgument_Animation(node.argumentValue(1), tokens), value: node.int(2) ?? 0)
        } else if node.api == focusSiteAPI {
            FocusSite(node: node, tokens: tokens)
        } else if node.api == navigationContainerAPI {
            NavigationContainer(node: node, tokens: tokens)
        } else if node.api == navigationTitleAPI {
            renderView(node.view(0), tokens)
        } else if node.api == navigationLinkAPI {
            tokens.control(AnyView(NavigationLinkView(node: node, tokens: tokens)), node)
        } else if node.api == tabViewAPI {
            TabViewContainer(node: node, tokens: tokens)
        } else if node.api == presentationAPI {
            PresentedReceiver(node: node, tokens: tokens)
        } else if node.api == presentationRootAPI {
            PresentationRoot(node: node, tokens: tokens)
        } else if node.api == presentationLayerAPI {
            PresentationLayer(node: node, tokens: tokens)
        } else if node.api == tagAPI {
            TaggedView(node: node, tokens: tokens)
        } else if node.api == implicitTagAPI {
            ImplicitlyTaggedViews(node: node, tokens: tokens)
        } else if node.api == splitViewAPI {
            SplitViewContainer(node: node, tokens: tokens)
        } else if node.api == selectionListAPI {
            SelectionListContainer(node: node, tokens: tokens)
        } else if node.api == pickerAPI {
            PickerContainer(node: node, tokens: tokens)
        } else if node.api == formattedFieldAPI {
            tokens.control(AnyView(FormattedField(node: node, tokens: tokens)), node)
        } else if node.api == datePickerAPI {
            tokens.control(AnyView(DatePickerView(node: node, tokens: tokens)), node)
        } else if node.api == dateTextAPI {
            DateText(node: node)
        } else if node.api == contentUnavailableSearchAPI {
            ContentUnavailableSearch(node: node)
        } else if node.api == computedBindingAPI {
            renderView(node.view(0), tokens.committing(node))
        } else if node.api == listEditingViewAPI {
            EditableRows(node: node, tokens: tokens)
        } else if node.api == taskModifierAPI {
            TaskModifier(node: node, tokens: tokens)
        } else if node.api == timerReceiverViewAPI || node.api == navigationDestinationSiteAPI {
            renderView(node.view(0), tokens)
        } else if node.api == refreshableAPI {
            RefreshableModifier(node: node, tokens: tokens)
        } else if node.api == keyboardTypeAPI || node.api == textContentTypeAPI {
            TextInputModifier(node: node, tokens: tokens)
        } else if node.api == toolbarAPI || node.api == searchableAPI {
            renderView(node.view(0), tokens)
        } else if node.api == navigationScreenAPI || node.api == toolbarItemAPI || node.api == tabAPI {
            EmptyView()
        } else if node.api != conditionalAPI {
            renderText(node, tokens)
        } else if node.int(0) == 0 {
            ChildViews(nodes: node.views(1), tokens: tokens)
        } else {
            ChildViews(nodes: node.views(1), tokens: tokens)
        }
    }
}

struct FocusSite: View {
    let node: ViewNode
    let tokens: RenderContext
    @FocusState private var isFocused: Bool

    var body: some View {
        let isWanted = node.bool(1) ?? false
        renderView(node.view(0), tokens)
            .focused($isFocused)
            .onChange(of: isFocused) { _, focused in
                guard focused != isWanted else { return }
                performAfterThisUpdate(node.action(focused ? 2 : 3))
            }
            .onChange(of: isWanted, initial: true) { _, wanted in
                guard wanted != isFocused else { return }
                isFocused = wanted
            }
    }

    private func performAfterThisUpdate(_ action: Int) {
        let perform = tokens.performUnattended
        RunLoop.main.perform {
            MainActor.assumeIsolated { perform(action) }
        }
    }
}

struct ChildViews: View {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            NodeView(node: nodes[index], tokens: tokens)
        }
    }
}

struct SandboxedChildViews: View {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        ChildViews(nodes: nodes, tokens: tokens)
            .environment(\.openURL, tokens.sandboxOpenURL ?? discardingOpenURL)
    }
}

private let interpolationAPI = -1
private let stringPartAPI = -2
private let formattedTextPartAPI = -7
let colorViewAPI = -9
private let textPartAPI = -12
private let changeObserverAPI = -15
private let focusSiteAPI = -16
private let animationObserverAPI = -17
private let axisAPI = -18

extension ViewNode {
    func cgFloat(_ index: Int) -> CGFloat? {
        double(index).map { CGFloat($0) }
    }

    func axis(_ index: Int) -> (x: CGFloat, y: CGFloat, z: CGFloat)? {
        guard case .view(let node)? = argumentValue(index), node.api == axisAPI,
              let x = node.cgFloat(0), let y = node.cgFloat(1), let z = node.cgFloat(2) else {
            return nil
        }
        return (x, y, z)
    }

    @MainActor
    func key(_ index: Int, _ tokens: RenderContext) -> LocalizedStringKey? {
        guard index < arguments.count, let argument = arguments[index] else { return nil }
        switch argument {
        case .string(let value):
            return LocalizedStringKey(value)
        case .view(let parts) where parts.api == interpolationAPI:
            if let literal = parts.onlyLiteral { return LocalizedStringKey(literal) }
            return parts.interpolatedKey(tokens)
        default:
            return nil
        }
    }

    func resource(_ index: Int) -> LocalizedStringResource? {
        localizationValue(index).map(isolatedResource)
    }

    private func localizationValue(_ index: Int) -> String.LocalizationValue? {
        guard index < arguments.count, let argument = arguments[index] else { return nil }
        switch argument {
        case .string(let value):
            return String.LocalizationValue(stringLiteral: value)
        case .view(let parts) where parts.api == interpolationAPI:
            if let literal = parts.onlyLiteral { return String.LocalizationValue(stringLiteral: literal) }
            return parts.interpolatedLocalizationValue()
        default:
            return nil
        }
    }

    private var onlyLiteral: String? {
        guard arguments.count == 1, case .string(let literal)?? = arguments.first else { return nil }
        return literal
    }

    private func interpolatedLocalizationValue() -> String.LocalizationValue {
        var interpolation = String.LocalizationValue.StringInterpolation(literalCapacity: 0, interpolationCount: arguments.count)
        for argument in arguments {
            switch argument {
            case .string(let literal)?:
                interpolation.appendLiteral(literal)
            case .int(let value)?:
                interpolation.appendInterpolation(value)
            case .double(let value)?:
                interpolation.appendInterpolation(value)
            case .view(let part)? where part.api == stringPartAPI:
                interpolation.appendInterpolation(part.string(0) ?? "")
            default:
                break
            }
        }
        return String.LocalizationValue(stringInterpolation: interpolation)
    }

    @MainActor
    private func interpolatedKey(_ tokens: RenderContext) -> LocalizedStringKey {
        var interpolation = LocalizedStringKey.StringInterpolation(literalCapacity: 0, interpolationCount: arguments.count)
        for argument in arguments {
            switch argument {
            case .string(let literal)?:
                interpolation.appendLiteral(literal)
            case .int(let value)?:
                interpolation.appendInterpolation(value)
            case .double(let value)?:
                interpolation.appendInterpolation(value)
            case .view(let part)? where part.api == stringPartAPI:
                interpolation.appendInterpolation(part.string(0) ?? "")
            case .view(let part)? where part.api == formattedTextPartAPI:
                part.appendFormatted(to: &interpolation)
            case .view(let part)? where part.api == formattedNumberPartViewAPI:
                part.appendFormattedNumber(to: &interpolation)
            case .view(let part)? where part.api == formattedDatePartViewAPI:
                part.appendFormattedDate(to: &interpolation)
            case .view(let part)? where part.api == dateStylePartViewAPI:
                part.appendDateStyle(to: &interpolation)
            case .view(let part)? where part.api == textPartAPI:
                interpolation.appendInterpolation(renderText(part.view(0), tokens))
            default:
                break
            }
        }
        return LocalizedStringKey(stringInterpolation: interpolation)
    }

    private func appendFormatted(to interpolation: inout LocalizedStringKey.StringInterpolation) {
        let specifier = string(1) ?? ""
        switch arguments.first {
        case .int(let value)??:
            interpolation.appendInterpolation(value, specifier: specifier)
        case .double(let value)??:
            interpolation.appendInterpolation(value, specifier: specifier)
        default:
            break
        }
    }
}

public struct ControlIdentity: Sendable, Hashable {
    public let isAction: Bool
    public let id: Int
}

extension ViewNode {
    public var runsItsActionWithoutAUser: Bool {
        api == changeObserverAPI || api == focusSiteAPI || api == customShapeAPI || api == canvasAPI || apisRunningTheirActionWithoutAUser.contains(api)
    }

    var controlIdentity: ControlIdentity? {
        for argument in arguments {
            switch argument {
            case .action(let id)?: return ControlIdentity(isAction: true, id: id)
            case .boolBinding(let id, _)?, .stringBinding(let id, _)?, .intBinding(let id, _)?, .doubleBinding(let id, _)?,
                 .optionalIntBinding(let id, _)?, .optionalDoubleBinding(let id, _)?:
                return ControlIdentity(isAction: false, id: id)
            default: continue
            }
        }
        return nil
    }
}

enum ElementID: Hashable {
    case number(Int, kind: Int)
    case text(String, kind: Int)
    case missing
}

extension ViewNode {
    var elementID: ElementID {
        let kind = int(2) ?? 0
        if let number = int(0) { return .number(number, kind: kind) }
        if let text = string(0) { return .text(text, kind: kind) }
        return .missing
    }
}

struct ContentUnavailableSearch: View {
    let node: ViewNode

    var body: some View {
        if let text = node.string(0) {
            ContentUnavailableView.search(text: text)
        } else {
            ContentUnavailableView.search
        }
    }
}
