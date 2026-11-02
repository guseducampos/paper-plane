import AppKit
import SwiftUI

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
    guard fitting.width <= maximumSnapshotSide, fitting.height <= maximumSnapshotSide else { return nil }
    host.frame = NSRect(x: 0, y: 0, width: max(fitting.width.rounded(.up), 1), height: max(fitting.height.rounded(.up), 1))
    let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = host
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
