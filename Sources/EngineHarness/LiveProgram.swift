import Engine
import EngineSwiftUI
import EngineVM
import SwiftUI
import ViewSnapshot

private let settledChecksForTasks = 3

@MainActor
public final class LiveProgram {
    public let session: ProgramSession
    public let model: ProgramModel
    private let live: LiveSnapshot
    public let build: Duration
    private var target: ControlKey?
    private let settledChecksNeeded: Int

    public init?(
        _ compiled: CompiledProgram, animates: Bool = false, showsNavigationBars: Bool = true, hostFrame: CGSize? = nil, hostAlignment: Alignment = .center,
        network: NetworkAccess = .none, capabilities: CapabilityAccess = .none, bridgeShape: BridgeShape = .processDefault,
        typedChainLedger: TypedChainLedger? = nil, lazyRowLimits: LazyRowTurnLimits = .standard, chrome: ProgramChrome = .platformDefault
    ) {
        let buildStart = ContinuousClock.now
        let session = ProgramSession(compiled, network: network, capabilities: capabilities, lazyRows: .onDemand, chrome: chrome)
        session.lazyRowTurnLimits = lazyRowLimits
        guard case .rendered(let first) = session.outcome else {
            _ = session.close()
            return nil
        }
        build = buildStart.duration(to: .now)
        settledChecksNeeded = compiled.usesTasks || compiled.usesGeometryReaders ? settledChecksForTasks : 1
        let model = ProgramModel(
            node: first,
            updates: session.updates,
            liveTasks: { session.liveTaskCount },
            failure: { session.failure },
            loadImage: { await session.loadImage($0) },
            drawShape: { session.shapePath(action: $0, fingerprint: $1, in: $2) },
            drawCanvas: { session.canvasDrawing(action: $0, fingerprint: $1, size: $2) },
            lazyRows: session.lazyRowHandlers
        )
        session.taskReady = { [weak model] event in model?.deliver(event) }
        session.taskFinished = { [weak model] token in model?.finishTask(token) }
        session.startPendingTasks()
        let view = ProgramView(model: model, decorateControl: { control, identity in
            let kind: ControlKind = identity.isAction ? .action : .binding
            return AnyView(control.background(FrameReporter(ControlKey(kind: kind, number: identity.id))))
        }, showsNavigationBars: showsNavigationBars, bridgeShape: bridgeShape, typedChainLedger: typedChainLedger)
        self.session = session
        self.model = model
        var located: (() -> ControlKey?)?
        let hosted = hostFrame.map { AnyView(view.frame(width: $0.width, height: $0.height, alignment: hostAlignment)) } ?? AnyView(view)
        live = LiveSnapshot(hosted, animates: animates) { step, frames in
            if let key = located?() { return frames.frames[key] }
            return model.node.map(session.splicingLazyRows).flatMap { EngineControls.key(for: step, in: $0) }.flatMap { frames.frames[$0] }
        }
        located = { [unowned self] in target }
    }

    public var controlTree: ViewNode? {
        model.node.map(session.splicingLazyRows)
    }

    public func perform(_ step: InteractionStep, onControl id: Int) -> Bool {
        target = ControlKey(kind: step.controlKind, number: id)
        defer { target = nil }
        return live.perform(step)
    }

    public func frame(ofControl id: Int, isAction: Bool) -> CGRect? {
        live.frame(of: ControlKey(kind: isAction ? .action : .binding, number: id))
    }

    public func click(at point: CGPoint) {
        live.click(at: point)
    }

    public var contentBounds: CGRect {
        live.contentBounds
    }

    public var largestScrolledContentHeight: CGFloat {
        live.largestScrolledContentHeight
    }

    public var windowTitle: String {
        live.windowTitle
    }

    public var windowHasToolbar: Bool {
        live.windowHasToolbar
    }

    public var windowHasSheetOrChild: Bool {
        live.windowHasSheetOrChild
    }

    public var windowHasSheet: Bool {
        live.windowHasSheet
    }

    public var childWindowClassNames: [String] {
        live.childWindowClassNames
    }

    public func contextMenuTitles(at point: CGPoint) -> [String] {
        live.contextMenuTitles(at: point)
    }

    public var firstFrame: Duration {
        build + live.firstDraw
    }

    public func perform(_ step: InteractionStep) -> Bool {
        live.perform(step)
    }

    public func image() -> Data? {
        live.image()
    }

    public func waitUntilIdle(limit: Duration = .seconds(30)) async -> Bool {
        let deadline = ContinuousClock.now + limit
        try? await Task.sleep(for: .milliseconds(1))
        var settledChecks = model.isSettled ? 1 : 0
        while settledChecks < settledChecksNeeded, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
            settledChecks = model.isSettled ? settledChecks + 1 : 0
        }
        return model.isSettled
    }

    public func performTimed(_ step: InteractionStep) -> ContinuousClock.Instant? {
        live.performTimed(step)
    }

    public func imageNow() -> Data? {
        live.imageNow()
    }

    public func animationSamples(after clicked: ContinuousClock.Instant) async -> [Data?] {
        var samples: [Data?] = []
        for seconds in animationSampleSeconds {
            try? await Task.sleep(until: clicked + .milliseconds(Int(seconds * 1000)), clock: .continuous)
            samples.append(live.imageNow())
        }
        try? await Task.sleep(until: clicked + .milliseconds(Int(animationSettleSeconds * 1000)), clock: .continuous)
        return samples
    }

    public func measure(_ step: InteractionStep, limit: Duration = .seconds(30)) async -> InteractionTiming? {
        let model = model
        guard let timing = await live.measure(step, limit: limit, isBusy: { !model.isSettled }) else { return nil }
        guard await waitUntilIdle(limit: limit) else { return nil }
        return timing
    }

    public func closeWindow() {
        live.finish()
    }

    public func finish() async -> LeakReport {
        live.finish()
        return await session.closeAfterTheBatch()
    }
}

public enum EngineControls {
    public static func key(for step: InteractionStep, in node: ViewNode) -> ControlKey? {
        switch step {
        case .press(let position), .doubleClick(let position), .hold(let position, _):
            return actionID(at: position, in: node).map { ControlKey(kind: .action, number: $0) }
        case .toggle(let position, _):
            guard let binding = binding(at: position, in: node), binding.isBool, binding.isUnique else { return nil }
            return ControlKey(kind: .binding, number: binding.id)
        case .type(let position, _), .submit(let position):
            guard let binding = binding(at: position, in: node), !binding.isBool, binding.isUnique else { return nil }
            return ControlKey(kind: .binding, number: binding.id)
        case .scroll, .rowAction:
            return nil
        }
    }

    public static func actionID(at position: Int, in root: ViewNode) -> Int? {
        var ids: [Int] = []
        func visit(_ node: ViewNode) {
            for argument in node.argumentsShownToTheUser {
                switch argument {
                case .action(let id)? where !node.runsItsActionWithoutAUser: ids.append(id)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: break
                }
            }
        }
        visit(root)
        return ids.indices.contains(position) ? ids[position] : nil
    }

    public static func bindings(in root: ViewNode) -> [ViewArgument] {
        var found: [ViewArgument] = []
        func visit(_ node: ViewNode) {
            for argument in node.argumentsShownToTheUser {
                switch argument {
                case let binding? where binding.isBinding || (node.isFormattedField && binding.isNumberBinding): found.append(binding)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: break
                }
            }
        }
        visit(root)
        return found
    }

    public static func binding(at position: Int, in root: ViewNode) -> (id: Int, isBool: Bool, isUnique: Bool)? {
        let arguments = bindings(in: root)
        guard arguments.indices.contains(position) else { return nil }
        let ids = arguments.map { argument -> Int in
            switch argument {
            case .boolBinding(let id, _), .stringBinding(let id, _), .intBinding(let id, _), .doubleBinding(let id, _),
                 .optionalIntBinding(let id, _), .optionalDoubleBinding(let id, _): id
            default: -1
            }
        }
        let id = ids[position]
        let isUnique = ids.filter { $0 == id }.count == 1
        if case .boolBinding = arguments[position] {
            return (id, true, isUnique)
        }
        return (id, false, isUnique)
    }
}

extension ViewArgument {
    public var isBinding: Bool {
        switch self {
        case .boolBinding, .stringBinding: true
        default: false
        }
    }

    var isNumberBinding: Bool {
        switch self {
        case .intBinding, .doubleBinding, .optionalIntBinding, .optionalDoubleBinding: true
        default: false
        }
    }
}

extension InteractionStep: Codable {
    private enum Keys: String, CodingKey {
        case toggle
        case to
        case type
        case text
        case doubleClick
        case hold
        case seconds
        case submit
        case scroll
        case rowAction
    }

    public init(from decoder: any Decoder) throws {
        if let index = try? decoder.singleValueContainer().decode(Int.self) {
            self = .press(index)
            return
        }
        let container = try decoder.container(keyedBy: Keys.self)
        if let index = try container.decodeIfPresent(Int.self, forKey: .toggle) {
            self = .toggle(index, to: try container.decode(Bool.self, forKey: .to))
        } else if let index = try container.decodeIfPresent(Int.self, forKey: .doubleClick) {
            self = .doubleClick(index)
        } else if let index = try container.decodeIfPresent(Int.self, forKey: .hold) {
            self = .hold(index, seconds: try container.decode(Double.self, forKey: .seconds))
        } else if let index = try container.decodeIfPresent(Int.self, forKey: .submit) {
            self = .submit(index)
        } else if let offset = try container.decodeIfPresent(Double.self, forKey: .scroll) {
            self = .scroll(to: offset)
        } else if let row = try container.decodeIfPresent(Int.self, forKey: .rowAction) {
            self = .rowAction(row)
        } else {
            self = .type(try container.decode(Int.self, forKey: .type), text: try container.decode(String.self, forKey: .text))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        if case .press(let index) = self {
            var single = encoder.singleValueContainer()
            try single.encode(index)
            return
        }
        var container = encoder.container(keyedBy: Keys.self)
        switch self {
        case .press: return
        case .toggle(let index, let value):
            try container.encode(index, forKey: .toggle)
            try container.encode(value, forKey: .to)
        case .doubleClick(let index):
            try container.encode(index, forKey: .doubleClick)
        case .hold(let index, let seconds):
            try container.encode(index, forKey: .hold)
            try container.encode(seconds, forKey: .seconds)
        case .submit(let index):
            try container.encode(index, forKey: .submit)
        case .scroll(let offset):
            try container.encode(offset, forKey: .scroll)
        case .rowAction(let row):
            try container.encode(row, forKey: .rowAction)
        case .type(let index, let text):
            try container.encode(index, forKey: .type)
            try container.encode(text, forKey: .text)
        }
    }
}

public enum TimingFailure: Error, CustomStringConvertible {
    case noView
    case stepFailed(InteractionStep)
    case stepChangedNothing(InteractionStep)
    case leaked(LeakReport)

    public var description: String {
        switch self {
        case .noView: "the program produced no view"
        case .stepFailed(let step): "step \(step) found no control or did not finish"
        case .stepChangedNothing(let step): "step \(step) changed nothing"
        case .leaked(let report): "the session leaked \(report.liveObjects) objects"
        }
    }
}

private struct UpdateRenderCount {
    let renders: Int
    let inAPass: Int
    let outsideAPass: Int
    let inSlices: Int

    @MainActor
    init(_ live: LiveProgram) {
        renders = live.session.rootViewRenders
        inAPass = live.model.updatesRenderedInAPass
        outsideAPass = live.model.updatesRenderedOutsideAPass
        inSlices = live.model.updatesFinishedInSlices
    }

    @MainActor
    func line(since live: LiveProgram) -> String {
        let now = UpdateRenderCount(live)
        return "renders \(now.renders - renders) updates in a pass \(now.inAPass - inAPass) outside a pass \(now.outsideAPass - outsideAPass) finished in slices \(now.inSlices - inSlices)"
    }
}

private func lazyRowLine(_ rows: LazyRowStatistics, leased: Int) -> String {
    "lazy rows requested \(rows.requests) built \(rows.builds) deferred \(rows.deferrals) leased \(leased) longest turn \(rows.longestTurnBuildTime / .milliseconds(1)) longest row steps \(rows.longestRowSteps)"
}

@MainActor
public func timeSteps(
    of compiled: CompiledProgram,
    steps: [InteractionStep],
    report: (String) -> Void
) async -> TimingFailure? {
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    guard let live = LiveProgram(compiled) else { return .noView }
    report(timingLine(first: live.firstFrame))
    let firstRows = live.session.takeLazyRowStatistics()
    if firstRows.requests > 0 {
        report(lazyRowLine(firstRows, leased: live.session.leasedLazyRowCount))
    }
    var failure: TimingFailure?
    for step in steps {
        let before = live.model.node
        let renders = UpdateRenderCount(live)
        guard let timing = await live.measure(step) else {
            failure = .stepFailed(step)
            break
        }
        let rows = live.session.takeLazyRowStatistics()
        guard live.model.node != before || (step.isScroll && rows.builds > 0) else {
            failure = .stepChangedNothing(step)
            break
        }
        report(timingLine(step: timing))
        report(renders.line(since: live))
        if rows.requests > 0 {
            report(lazyRowLine(rows, leased: live.session.leasedLazyRowCount))
        }
    }
    let leftover = await live.finish()
    if failure == nil, leftover != LeakReport(liveObjects: 0, liveBytes: 0) {
        failure = .leaked(leftover)
    }
    return failure
}
