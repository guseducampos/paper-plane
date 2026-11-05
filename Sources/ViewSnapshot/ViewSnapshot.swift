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

@MainActor
final class Recorded<Value> {
    private var nextIndex = 0
    private var freeIndices: Set<Int> = []
    private(set) var values: [Int: Value] = [:]

    nonisolated init() {}

    func reset() {
        nextIndex = 0
        values = [:]
        freeIndices = []
    }

    func claimIndex() -> Int {
        if let free = freeIndices.min() {
            freeIndices.remove(free)
            return free
        }
        defer { nextIndex += 1 }
        return nextIndex
    }

    func record(_ value: Value, at index: Int) {
        values[index] = value
    }

    func release(_ index: Int) {
        values[index] = nil
        freeIndices.insert(index)
    }
}

@MainActor
let recordedActions = Recorded<() -> Void>()

@MainActor
let recordedBindings = Recorded<(InteractionStep) -> Bool>()

@MainActor
final class RecordedSlot<Value> {
    private var index: Int?
    private let registry: Recorded<Value>

    init(_ registry: Recorded<Value>) {
        self.registry = registry
    }

    func record(_ value: Value) {
        registry.record(value, at: claimedIndex())
    }

    func release() {
        registry.release(claimedIndex())
    }

    private func claimedIndex() -> Int {
        if let index { return index }
        let claimed = registry.claimIndex()
        index = claimed
        return claimed
    }
}

public enum InteractionStep: Sendable, Equatable {
    case press(Int)
    case toggle(Int, to: Bool)
    case type(Int, text: String)
}

private func boolWriter(_ binding: Binding<Bool>) -> (InteractionStep) -> Bool {
    { step in
        guard case .toggle(_, let value) = step else { return false }
        binding.wrappedValue = value
        return true
    }
}

private func textWriter(_ binding: Binding<String>) -> (InteractionStep) -> Bool {
    { step in
        guard case .type(_, let text) = step else { return false }
        binding.wrappedValue = text
        return true
    }
}

public struct RecordingButton<Label: View>: View {
    private let action: @MainActor () -> Void
    private let label: Label
    @State private var slot = RecordedSlot(recordedActions)

    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    public var body: some View {
        let _ = slot.record(action)
        SwiftUI.Button(action: action) { label }
            .onDisappear { slot.release() }
    }
}

extension RecordingButton where Label == Text {
    public init(_ title: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.init(action: action) { Text(title) }
    }
}

public struct RecordingToggle<Label: View>: View {
    private let control: RecordedControl

    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {
        control = RecordedControl(writer: boolWriter(isOn), content: SwiftUI.Toggle(isOn: isOn, label: label))
    }

    fileprivate init(isOn: Binding<Bool>, content: some View) {
        control = RecordedControl(writer: boolWriter(isOn), content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingToggle where Label == Text {
    public init(_ titleKey: LocalizedStringKey, isOn: Binding<Bool>) {
        self.init(isOn: isOn, content: SwiftUI.Toggle(titleKey, isOn: isOn))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, isOn: Binding<Bool>) {
        self.init(isOn: isOn, content: SwiftUI.Toggle(title, isOn: isOn))
    }
}

public struct RecordingTextField<Label: View>: View {
    private let control: RecordedControl

    public init(text: Binding<String>, @ViewBuilder label: () -> Label) {
        control = RecordedControl(writer: textWriter(text), content: SwiftUI.TextField(text: text, label: label))
    }

    public init(text: Binding<String>, axis: Axis, @ViewBuilder label: () -> Label) {
        control = RecordedControl(writer: textWriter(text), content: SwiftUI.TextField(text: text, axis: axis, label: label))
    }

    fileprivate init(text: Binding<String>, content: some View) {
        control = RecordedControl(writer: textWriter(text), content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingTextField where Label == Text {
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>) {
        self.init(text: text, content: SwiftUI.TextField(titleKey, text: text))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, text: Binding<String>) {
        self.init(text: text, content: SwiftUI.TextField(title, text: text))
    }

    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, axis: Axis) {
        self.init(text: text, content: SwiftUI.TextField(titleKey, text: text, axis: axis))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, text: Binding<String>, axis: Axis) {
        self.init(text: text, content: SwiftUI.TextField(title, text: text, axis: axis))
    }
}

public struct RecordingSecureField<Label: View>: View {
    private let control: RecordedControl

    public init(text: Binding<String>, @ViewBuilder label: () -> Label) {
        control = RecordedControl(writer: textWriter(text), content: SwiftUI.SecureField(text: text, label: label))
    }

    fileprivate init(text: Binding<String>, content: some View) {
        control = RecordedControl(writer: textWriter(text), content: content)
    }

    public var body: some View {
        control
    }
}

extension RecordingSecureField where Label == Text {
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>) {
        self.init(text: text, content: SwiftUI.SecureField(titleKey, text: text))
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, text: Binding<String>) {
        self.init(text: text, content: SwiftUI.SecureField(title, text: text))
    }
}

private struct RecordedControl: View {
    let writer: (InteractionStep) -> Bool
    let content: AnyView
    @State private var slot = RecordedSlot(recordedBindings)

    init(writer: @escaping (InteractionStep) -> Bool, content: some View) {
        self.writer = writer
        self.content = AnyView(content)
    }

    var body: some View {
        let _ = slot.record(writer)
        content.onDisappear { slot.release() }
    }
}

@MainActor
public final class LiveSnapshot {
    private let host: NSHostingView<AnyView>
    private let performStep: (InteractionStep) -> Bool

    public init(_ view: some View, perform: ((InteractionStep) -> Bool)? = nil) {
        _ = NSApplication.shared
        recordedActions.reset()
        recordedBindings.reset()
        let framed = view.environment(\.colorScheme, .light).background(Color.white)
        host = NSHostingView(rootView: AnyView(framed))
        host.appearance = NSAppearance(named: .aqua)
        performStep = { step in
            if let perform { return perform(step) }
            switch step {
            case .press(let index):
                guard let action = recordedActions.values[index] else { return false }
                action()
                return true
            case .toggle(let index, _), .type(let index, _):
                return recordedBindings.values[index]?(step) == true
            }
        }
        sharedWindow.contentView = host
        settle()
    }

    public func press(button index: Int) -> Bool {
        perform(.press(index))
    }

    public func perform(_ step: InteractionStep) -> Bool {
        let performed = performStep(step)
        settle()
        return performed
    }

    public func image() -> Data? {
        settle()
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }

    private func settle() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        let fitting = host.fittingSize
        let size = CGSize(width: max(fitting.width.rounded(.up), 1), height: max(fitting.height.rounded(.up), 1))
        sharedWindow.setContentSize(size)
        host.frame = NSRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
    }

    public func finish() {
        sharedWindow.contentView = nil
    }
}

@MainActor
public func writeInteractiveSnapshots(of view: some View, steps: [InteractionStep], toDirectory path: String) -> Bool {
    let live = LiveSnapshot(view)
    defer { live.finish() }
    let images = [live.image()] + steps.map { step -> Data? in
        guard live.perform(step) else { return nil }
        return live.image()
    }
    for (index, image) in images.enumerated() {
        guard let image, FileManager.default.createFile(atPath: "\(path)/\(index).png", contents: image) else {
            return false
        }
    }
    return true
}

@MainActor
public func writeSnapshot(of view: some View, toPath path: String) -> Bool {
    guard let data = snapshotPNG(of: view) else { return false }
    return FileManager.default.createFile(atPath: path, contents: data)
}
