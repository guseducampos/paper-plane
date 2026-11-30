import AppKit
import SwiftUI

private let maximumSnapshotArea: CGFloat = 16_000_000
private let maximumSnapshotSide: CGFloat = 8192

@MainActor
public func snapshotPNG(of view: some View) -> Data? {
    _ = NSApplication.shared
    let framed = view
        .environment(\.colorScheme, .light)
        .background(Color.white)
    let host = NSHostingView(rootView: framed)
    host.appearance = NSAppearance(named: .aqua)
    let fitting = host.fittingSize
    let size = CGSize(width: max(fitting.width.rounded(.up), 1), height: max(fitting.height.rounded(.up), 1))
    guard size.width <= maximumSnapshotSide, size.height <= maximumSnapshotSide,
          size.width * size.height <= maximumSnapshotArea else {
        return nil
    }
    return draw(host, size: size)
}

@MainActor
public func snapshotPNG(of view: some View, inFixedSize size: CGSize) -> Data? {
    _ = NSApplication.shared
    return draw(NSHostingView(rootView: view), size: size)
}

@MainActor
private let sharedWindow: NSWindow = {
    let frame = NSRect(x: 0, y: 0, width: 1, height: 1)
    let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    return window
}()

@MainActor
private func draw(_ host: NSView, size: CGSize) -> Data? {
    host.frame = NSRect(origin: .zero, size: size)
    sharedWindow.setContentSize(size)
    sharedWindow.contentView = host
    defer { sharedWindow.contentView = nil }
    _ = host.fittingSize
    host.frame = NSRect(origin: .zero, size: size)
    host.layoutSubtreeIfNeeded()
    guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
    host.cacheDisplay(in: host.bounds, to: bitmap)
    return bitmap.representation(using: .png, properties: [:])
}

public enum ControlKind: Sendable, Hashable {
    case action
    case binding
}

public struct ControlKey: Sendable, Hashable {
    public let kind: ControlKind
    public let number: Int

    public init(kind: ControlKind, number: Int) {
        self.kind = kind
        self.number = number
    }
}

@MainActor
public final class ControlFrames {
    public private(set) var frames: [ControlKey: CGRect] = [:]
    private var nextNumbers: [ControlKind: Int] = [:]
    private var freeNumbers: [ControlKind: Set<Int>] = [:]

    public init() {}

    func record(_ frame: CGRect, for key: ControlKey) {
        frames[key] = frame
    }

    func claimNumber(_ kind: ControlKind) -> Int {
        if let free = freeNumbers[kind]?.min() {
            freeNumbers[kind]?.remove(free)
            return free
        }
        let number = nextNumbers[kind, default: 0]
        nextNumbers[kind] = number + 1
        return number
    }

    func release(_ key: ControlKey) {
        frames[key] = nil
        freeNumbers[key.kind, default: []].insert(key.number)
    }
}

extension EnvironmentValues {
    @Entry public var controlFrames: ControlFrames? = nil
}

public struct FrameReporter: View {
    private let key: ControlKey
    @Environment(\.controlFrames) private var frames

    public init(_ key: ControlKey) {
        self.key = key
    }

    public var body: some View {
        GeometryReader { proxy in
            let _ = frames?.record(proxy.frame(in: .global), for: key)
            Color.clear
        }
    }
}

@MainActor
final class RecordedSlot {
    private let kind: ControlKind
    private var number: Int?

    init(_ kind: ControlKind) {
        self.kind = kind
    }

    func key(in frames: ControlFrames?) -> ControlKey {
        if let number { return ControlKey(kind: kind, number: number) }
        let claimed = frames?.claimNumber(kind) ?? 0
        number = claimed
        return ControlKey(kind: kind, number: claimed)
    }

    func release(from frames: ControlFrames?) {
        frames?.release(key(in: frames))
    }
}

public enum InteractionStep: Sendable, Equatable {
    case press(Int)
    case doubleClick(Int)
    case hold(Int, seconds: Double)
    case toggle(Int, to: Bool)
    case type(Int, text: String)
    case submit(Int)
    case scroll(to: Double)
    case rowAction(Int)

    public var isScroll: Bool {
        if case .scroll = self { return true }
        return false
    }

    public var controlKind: ControlKind {
        switch self {
        case .press, .doubleClick, .hold, .scroll, .rowAction: .action
        case .toggle, .type, .submit: .binding
        }
    }

    public var controlNumber: Int {
        switch self {
        case .press(let number), .doubleClick(let number), .hold(let number, _), .toggle(let number, _), .type(let number, _),
             .submit(let number):
            number
        case .scroll, .rowAction:
            -1
        }
    }
}

public struct RecordingButton<Label: View>: View {
    private let control: RecordedControl

    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .action, content: SwiftUI.Button(action: action, label: label))
    }

    fileprivate init(content: some View) {
        control = RecordedControl(kind: .action, content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingButton where Label == Text {
    public init(_ titleKey: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(titleKey, action: action))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(title, action: action))
    }

    public init(_ titleKey: LocalizedStringKey, role: ButtonRole?, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(titleKey, role: role, action: action))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, role: ButtonRole?, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(title, role: role, action: action))
    }
}

extension RecordingButton where Label == SwiftUI.Label<Text, Image> {
    public init(_ titleKey: LocalizedStringKey, systemImage: String, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(titleKey, systemImage: systemImage, action: action))
    }

    public init(_ titleKey: LocalizedStringKey, systemImage: String, role: ButtonRole?, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(titleKey, systemImage: systemImage, role: role, action: action))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, systemImage: String, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(title, systemImage: systemImage, action: action))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, systemImage: String, role: ButtonRole?, action: @escaping @MainActor () -> Void) {
        self.init(content: SwiftUI.Button(title, systemImage: systemImage, role: role, action: action))
    }
}

public struct RecordingToggle<Label: View>: View {
    private let control: RecordedControl

    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .binding, content: SwiftUI.Toggle(isOn: isOn, label: label))
    }

    fileprivate init(content: some View) {
        control = RecordedControl(kind: .binding, content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingToggle where Label == Text {
    public init(_ titleKey: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(content: SwiftUI.Toggle(titleKey, isOn: isOn))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, isOn: Binding<Bool>) {
        self.init(content: SwiftUI.Toggle(title, isOn: isOn))
    }
}

extension RecordingToggle where Label == SwiftUI.Label<Text, Image> {
    public init(_ titleKey: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>) {
        self.init(content: SwiftUI.Toggle(titleKey, systemImage: systemImage, isOn: isOn))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, systemImage: String, isOn: Binding<Bool>) {
        self.init(content: SwiftUI.Toggle(title, systemImage: systemImage, isOn: isOn))
    }
}

public struct RecordingTextField<Label: View>: View {
    private let control: RecordedControl

    public init(text: Binding<String>, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .binding, content: SwiftUI.TextField(text: text, label: label))
    }

    public init(text: Binding<String>, axis: Axis, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .binding, content: SwiftUI.TextField(text: text, axis: axis, label: label))
    }

    fileprivate init(content: some View) {
        control = RecordedControl(kind: .binding, content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingTextField where Label == Text {
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>) {
        self.init(content: SwiftUI.TextField(titleKey, text: text))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, text: Binding<String>) {
        self.init(content: SwiftUI.TextField(title, text: text))
    }

    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, axis: Axis) {
        self.init(content: SwiftUI.TextField(titleKey, text: text, axis: axis))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, text: Binding<String>, axis: Axis) {
        self.init(content: SwiftUI.TextField(title, text: text, axis: axis))
    }

    public init<F: ParseableFormatStyle>(_ titleKey: LocalizedStringKey, value: Binding<F.FormatInput>, format: F) where F.FormatOutput == String {
        self.init(content: SwiftUI.TextField(titleKey, value: value, format: format))
    }

    @_disfavoredOverload
    public init<S: StringProtocol, F: ParseableFormatStyle>(_ title: S, value: Binding<F.FormatInput>, format: F) where F.FormatOutput == String {
        self.init(content: SwiftUI.TextField(title, value: value, format: format))
    }

    public init<F: ParseableFormatStyle>(_ titleKey: LocalizedStringKey, value: Binding<F.FormatInput?>, format: F) where F.FormatOutput == String {
        self.init(content: SwiftUI.TextField(titleKey, value: value, format: format))
    }

    @_disfavoredOverload
    public init<S: StringProtocol, F: ParseableFormatStyle>(_ title: S, value: Binding<F.FormatInput?>, format: F) where F.FormatOutput == String {
        self.init(content: SwiftUI.TextField(title, value: value, format: format))
    }
}

public struct RecordingNavigationLink<Label: View, Destination: View>: View {
    private let control: RecordedControl

    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .action, content: SwiftUI.NavigationLink(destination: destination, label: label))
    }

    public init(destination: Destination, @ViewBuilder label: () -> Label) {
        control = RecordedControl(kind: .action, content: SwiftUI.NavigationLink(destination: { destination }, label: label))
    }

    fileprivate init(content: some View) {
        control = RecordedControl(kind: .action, content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingNavigationLink where Label == Text {
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder destination: () -> Destination) {
        self.init(content: SwiftUI.NavigationLink(titleKey, destination: destination))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, @ViewBuilder destination: () -> Destination) {
        self.init(content: SwiftUI.NavigationLink(title, destination: destination))
    }
}

extension RecordingNavigationLink where Destination == Never {
    public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) {
        self.init(content: SwiftUI.NavigationLink(value: value, label: label))
    }
}

extension RecordingNavigationLink where Label == Text, Destination == Never {
    public init<P: Hashable>(_ titleKey: LocalizedStringKey, value: P?) {
        self.init(content: SwiftUI.NavigationLink(titleKey, value: value))
    }

    @_disfavoredOverload
    public init<S: StringProtocol, P: Hashable>(_ title: S, value: P?) {
        self.init(content: SwiftUI.NavigationLink(title, value: value))
    }
}

extension View {
    public func recordingOnTapGesture(count: Int = 1, perform action: @escaping () -> Void) -> some View {
        RecordedControl(kind: .action, content: onTapGesture(count: count, perform: action))
    }

    public func recordingOnLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        perform action: @escaping () -> Void
    ) -> some View {
        RecordedControl(kind: .action, content: onLongPressGesture(minimumDuration: minimumDuration, maximumDistance: maximumDistance, perform: action))
    }

    public func recordingOnSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping () -> Void) -> some View {
        RecordedControl(kind: .action, content: onSubmit(of: triggers, action))
    }
}

public func withRecordingGestures(_ source: String) -> String {
    var result = source
    for name in ["onTapGesture", "onLongPressGesture", "onSubmit"] {
        let recording = "recordingO" + name.dropFirst()
        result = result.replacingOccurrences(of: "\\.\(name)\\b", with: ".\(recording)", options: .regularExpression)
    }
    return result
}

private struct RecordedControl: View {
    let content: AnyView
    @State private var slot: RecordedSlot
    @Environment(\.controlFrames) private var frames

    init(kind: ControlKind, content: some View) {
        self.content = AnyView(content)
        _slot = State(initialValue: RecordedSlot(kind))
    }

    var body: some View {
        content
            .background(FrameReporter(slot.key(in: frames)))
            .onDisappear { slot.release(from: frames) }
    }
}

public struct InteractionTiming: Sendable {
    public let total: Duration
    public let longestStall: Duration
}

private let settledTicks = 2
public let animationSettleSeconds = 2.6
public let animationSampleSeconds = [0.2, 0.9]
private let toggleBoxInset: CGFloat = 7
private let deleteKeyCode: UInt16 = 51
private let returnKeyCode: UInt16 = 36

@MainActor
public final class LiveSnapshot {
    private let host: NSHostingView<AnyView>
    private let window: NSWindow
    private let frames = ControlFrames()
    private let locate: (InteractionStep, ControlFrames) -> CGRect?
    public private(set) var firstDraw: Duration = .zero

    public convenience init(_ view: some View, animates: Bool = false) {
        self.init(view, animates: animates) { step, frames in
            frames.frames[ControlKey(kind: step.controlKind, number: step.controlNumber)]
        }
    }

    public init(_ view: some View, animates: Bool = false, locate: @escaping (InteractionStep, ControlFrames) -> CGRect?) {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let disablingAnimations = { (transaction: inout SwiftUI.Transaction) in
            guard !animates else { return }
            transaction.animation = nil
            transaction.disablesAnimations = true
        }
        let framed = view
            .transaction(disablingAnimations)
            .environment(\.controlFrames, frames)
            .environment(\.colorScheme, .light)
            .background(Color.white)
            .transaction(disablingAnimations)
        host = NSHostingView(rootView: AnyView(framed))
        host.appearance = NSAppearance(named: .aqua)
        self.locate = locate
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 1, height: 1), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.contentView = host
        window.orderFrontRegardless()
        let drawStart = ContinuousClock.now
        fitAndDraw()
        firstDraw = drawStart.duration(to: .now)
        settle()
    }

    public func press(button index: Int) -> Bool {
        perform(.press(index))
    }

    public func frame(of key: ControlKey) -> CGRect? {
        settle()
        return frames.frames[key]
    }

    public var largestScrolledContentHeight: CGFloat {
        descendants(of: host).compactMap { ($0 as? NSScrollView)?.documentView?.frame.height }.max() ?? 0
    }

    public var contentBounds: CGRect {
        host.bounds
    }

    public var windowTitle: String {
        window.title
    }

    public var windowHasToolbar: Bool {
        window.toolbar != nil
    }

    public var windowHasSheetOrChild: Bool {
        window.attachedSheet != nil || !(window.childWindows ?? []).isEmpty
    }

    public var windowHasSheet: Bool {
        window.attachedSheet != nil
    }

    public var childWindowClassNames: [String] {
        (window.childWindows ?? []).map { String(describing: type(of: $0)) }
    }

    public func contextMenuTitles(at point: CGPoint) -> [String] {
        settle()
        let location = host.convert(NSPoint(x: point.x, y: point.y), to: nil)
        guard let target = window.contentView?.hitTest(location), let event = NSEvent.mouseEvent(
            with: .rightMouseDown,
            location: location,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        ) else { return [] }
        let menu = target.menu(for: event) ?? NSView.defaultMenu
        return [String(describing: type(of: target))] + (menu?.items.map(\.title) ?? [])
    }

    public var isEditingText: Bool {
        window.firstResponder is NSTextView
    }

    public func textFieldFrames() -> [CGRect] {
        settle()
        return descendants(of: host).filter { $0 is NSTextField }.map { host.convert($0.bounds, from: $0) }
    }

    public func focusRingFrames() -> [CGRect] {
        settle()
        return descendants(of: host).filter { String(describing: type(of: $0)).hasSuffix("FocusRingView") }.map { host.convert($0.bounds, from: $0) }
    }

    private func descendants(of view: NSView) -> [NSView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }

    public func click(at point: CGPoint) {
        settle()
        click(at: point, count: 1)
        settle()
    }

    public func perform(_ step: InteractionStep) -> Bool {
        guard begin(step) != nil else { return false }
        settle()
        endEditing()
        return true
    }

    public func begin(_ step: InteractionStep) -> ContinuousClock.Instant? {
        settle()
        if case .scroll(let offset) = step {
            return scroll(to: offset)
        }
        if case .rowAction(let row) = step {
            return performFirstTrailingAction(ofRow: row)
        }
        guard let frame = locate(step, frames) else { return nil }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        switch step {
        case .press:
            return click(at: center)
        case .doubleClick:
            click(at: center)
            return click(at: center, count: 2)
        case .hold(_, let seconds):
            return click(at: center, holding: seconds)
        case .toggle:
            return click(at: CGPoint(x: frame.minX + toggleBoxInset, y: frame.midY))
        case .submit:
            click(at: center)
            settle()
            guard window.firstResponder is NSTextView else { return nil }
            let start = ContinuousClock.now
            press(key: "\r", code: returnKeyCode)
            return start
        case .scroll, .rowAction:
            return nil
        case .type(_, let text):
            click(at: center)
            settle()
            guard let editor = window.firstResponder as? NSTextView else { return nil }
            editor.isAutomaticSpellingCorrectionEnabled = false
            editor.isAutomaticTextReplacementEnabled = false
            editor.isAutomaticQuoteSubstitutionEnabled = false
            editor.isAutomaticDashSubstitutionEnabled = false
            editor.isAutomaticTextCompletionEnabled = false
            editor.inlinePredictionType = .no
            editor.selectAll(nil)
            let start = ContinuousClock.now
            if text.isEmpty {
                press(key: "\u{7F}", code: deleteKeyCode)
            }
            for character in text {
                press(key: String(character), code: 0)
            }
            return start
        }
    }

    private func scroll(to offset: Double) -> ContinuousClock.Instant? {
        let scrollViews = descendants(of: host).compactMap { $0 as? NSScrollView }
        guard let scrollView = scrollViews.max(by: { scrolledArea($0) < scrolledArea($1) }) else { return nil }
        let start = ContinuousClock.now
        scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.origin.x, y: offset))
        scrollView.reflectScrolledClipView(scrollView.contentView)
        return start
    }

    private func performFirstTrailingAction(ofRow row: Int) -> ContinuousClock.Instant? {
        typealias RowActionHandler = @convention(block) (NSTableViewRowAction, Int) -> Void
        guard let table = descendants(of: host).compactMap({ $0 as? NSTableView }).first, row < table.numberOfRows,
              let action = table.delegate?.tableView?(table, rowActionsForRow: row, edge: .trailing).first,
              class_getProperty(type(of: action), "handler") != nil, let handler = action.value(forKey: "handler") else { return nil }
        let start = ContinuousClock.now
        unsafeBitCast(handler as AnyObject, to: RowActionHandler.self)(action, row)
        return start
    }

    private func scrolledArea(_ scrollView: NSScrollView) -> CGFloat {
        guard let document = scrollView.documentView else { return 0 }
        return document.frame.width * document.frame.height
    }

    private func endEditing() {
        guard window.firstResponder is NSTextView else { return }
        window.makeFirstResponder(nil)
        settle()
    }

    public func measure(
        _ step: InteractionStep,
        limit: Duration = .seconds(30),
        isBusy: @MainActor () -> Bool = { false }
    ) async -> InteractionTiming? {
        guard let start = begin(step) else { return nil }
        let deadline = start + limit
        var last = ContinuousClock.now
        var longest = start.duration(to: last)
        var quietTicks = 0
        while quietTicks < settledTicks, last < deadline {
            do {
                try await _Concurrency.Task.sleep(for: .milliseconds(1))
            } catch {
                return nil
            }
            let now = ContinuousClock.now
            longest = max(longest, last.duration(to: now))
            last = now
            quietTicks = isBusy() ? 0 : quietTicks + 1
        }
        guard !isBusy() else { return nil }
        fitAndDraw()
        let end = ContinuousClock.now
        longest = max(longest, last.duration(to: end))
        endEditing()
        return InteractionTiming(total: start.duration(to: end), longestStall: longest)
    }

    @discardableResult
    private func click(at point: CGPoint, count: Int = 1, holding seconds: Double = 0) -> ContinuousClock.Instant {
        let location = host.convert(NSPoint(x: point.x, y: point.y), to: nil)
        var lastSent = ContinuousClock.now
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if type == .leftMouseUp, seconds > 0 {
                RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
            } else if count == 1 {
                settle()
            }
            lastSent = .now
            guard let event = NSEvent.mouseEvent(
                with: type,
                location: location,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: 0,
                clickCount: count,
                pressure: 1
            ) else { continue }
            window.sendEvent(event)
        }
        return lastSent
    }

    private func press(key: String, code: UInt16) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(
                with: type,
                location: .zero,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                characters: key,
                charactersIgnoringModifiers: key,
                isARepeat: false,
                keyCode: code
            ) else { continue }
            window.sendEvent(event)
        }
    }

    public func image() -> Data? {
        settle()
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }

    public func performTimed(_ step: InteractionStep) -> ContinuousClock.Instant? {
        guard let start = begin(step) else { return nil }
        endEditing()
        return start
    }

    public func wait(until instant: ContinuousClock.Instant) {
        let remaining = ContinuousClock.now.duration(to: instant)
        guard remaining > .zero else { return }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: Double(remaining.components.attoseconds) / 1e18 + Double(remaining.components.seconds)))
    }

    public func imageNow() -> Data? {
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }

    private func settle() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        fit()
    }

    private func fit() {
        let fitting = host.fittingSize
        let size = CGSize(width: max(fitting.width.rounded(.up), 1), height: max(fitting.height.rounded(.up), 1))
        window.setContentSize(size)
        host.frame = NSRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
    }

    private func fitAndDraw() {
        fit()
        host.display()
    }

    public func finish() {
        window.orderOut(nil)
        window.contentView = nil
        window.close()
    }
}

@MainActor
public func writeInteractiveSnapshots(of view: some View, steps: [InteractionStep], animates: Bool = false, toDirectory path: String) -> Bool {
    let live = LiveSnapshot(view, animates: animates)
    defer { live.finish() }
    var samples: [String: Data?] = [:]
    let images = [live.image()] + steps.enumerated().map { index, step -> Data? in
        guard animates else {
            guard live.perform(step) else { return nil }
            return live.image()
        }
        guard let clicked = live.performTimed(step) else { return nil }
        for (sample, seconds) in animationSampleSeconds.enumerated() {
            live.wait(until: clicked + .milliseconds(Int(seconds * 1000)))
            samples["\(index + 1)-sample\(sample)"] = live.imageNow()
        }
        live.wait(until: clicked + .milliseconds(Int(animationSettleSeconds * 1000)))
        return live.image()
    }
    let named = images.enumerated().map { ("\($0.offset)", $0.element) } + samples.map { ($0.key, $0.value) }
    for (name, image) in named {
        guard let image, FileManager.default.createFile(atPath: "\(path)/\(name).png", contents: image) else {
            return false
        }
    }
    return true
}

public func timingLine(first: Duration) -> String {
    "first \(first / .milliseconds(1))"
}

public func timingLine(step timing: InteractionTiming) -> String {
    "step \(timing.total / .milliseconds(1)) \(timing.longestStall / .milliseconds(1))"
}

@MainActor
public func writeInteractionTimings(of view: some View, steps: [InteractionStep]) async -> Bool {
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    let live = LiveSnapshot(view)
    defer { live.finish() }
    print(timingLine(first: live.firstDraw))
    for step in steps {
        guard let timing = await live.measure(step) else { return false }
        print(timingLine(step: timing))
    }
    return true
}

@MainActor
public func writeSnapshot(of view: some View, toPath path: String) -> Bool {
    guard let data = snapshotPNG(of: view) else { return false }
    return FileManager.default.createFile(atPath: path, contents: data)
}
