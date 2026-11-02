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
    host.layoutSubtreeIfNeeded()
    guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
    host.cacheDisplay(in: host.bounds, to: bitmap)
    return bitmap.representation(using: .png, properties: [:])
}

@MainActor
public func writeSnapshot(of view: some View, toPath path: String) -> Bool {
    guard let data = snapshotPNG(of: view) else { return false }
    return FileManager.default.createFile(atPath: path, contents: data)
}
