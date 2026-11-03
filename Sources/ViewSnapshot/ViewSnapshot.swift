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
enum RecordedActions {
    static var nextIndex = 0
    static var actions: [Int: () -> Void] = [:]
    static var freeIndices: Set<Int> = []

    static func reset() {
        nextIndex = 0
        actions = [:]
        freeIndices = []
    }

    static func claimIndex() -> Int {
        if let free = freeIndices.min() {
            freeIndices.remove(free)
            return free
        }
        defer { nextIndex += 1 }
        return nextIndex
    }

    static func release(_ index: Int) {
        actions[index] = nil
        freeIndices.insert(index)
    }
}

@MainActor
final class RecordedSlot {
    private var index: Int?

    nonisolated init() {}

    func claimedIndex() -> Int {
        if let index { return index }
        let claimed = RecordedActions.claimIndex()
        index = claimed
        return claimed
    }
}

public struct RecordingButton<Label: View>: View {
    private let action: @MainActor () -> Void
    private let label: Label
    @State private var slot = RecordedSlot()

    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    public var body: some View {
        let _ = RecordedActions.actions[slot.claimedIndex()] = action
        SwiftUI.Button(action: action) { label }
            .onDisappear { RecordedActions.release(slot.claimedIndex()) }
    }
}

extension RecordingButton where Label == Text {
    public init(_ title: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.init(action: action) { Text(title) }
    }
}

@MainActor
public final class LiveSnapshot {
    private let host: NSHostingView<AnyView>
    private let pressAction: (Int) -> Bool

    public init(_ view: some View, press: ((Int) -> Bool)? = nil) {
        _ = NSApplication.shared
        RecordedActions.reset()
        let framed = view.environment(\.colorScheme, .light).background(Color.white)
        host = NSHostingView(rootView: AnyView(framed))
        host.appearance = NSAppearance(named: .aqua)
        pressAction = { index in
            if let press { return press(index) }
            guard let action = RecordedActions.actions[index] else { return false }
            action()
            return true
        }
        sharedWindow.contentView = host
        settle()
    }

    public func press(button index: Int) -> Bool {
        let pressed = pressAction(index)
        settle()
        return pressed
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
public func writeInteractiveSnapshots(of view: some View, presses: [Int], toDirectory path: String) -> Bool {
    let live = LiveSnapshot(view)
    defer { live.finish() }
    let images = [live.image()] + presses.map { index -> Data? in
        guard live.press(button: index) else { return nil }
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
