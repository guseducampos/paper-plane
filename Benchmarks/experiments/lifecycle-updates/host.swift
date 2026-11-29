import AppKit
import SwiftUI

nonisolated(unsafe) var turn = 0

func observeTurns() {
    let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, CFIndex.max) { _, _ in
        turn += 1
    }
    CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
}

@MainActor
func settle(_ milliseconds: Int) {
    let end = Date().addingTimeInterval(Double(milliseconds) / 1000)
    while Date() < end {
        RunLoop.main.run(mode: .default, before: end)
    }
}

@MainActor
func scrollViews(in view: NSView) -> [NSScrollView] {
    var found: [NSScrollView] = []
    if let scroll = view as? NSScrollView { found.append(scroll) }
    for child in view.subviews { found += scrollViews(in: child) }
    return found
}

@MainActor
func main() {
    setvbuf(stdout, nil, _IOLBF, 0)
    NSApplication.shared.setActivationPolicy(.accessory)
    observeTurns()
    let hosting = NSHostingView(rootView: ContentView())
    let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
    window.contentView = hosting
    window.animationBehavior = .none
    window.orderFrontRegardless()
    print("-- first frame, turn \(turn)")
    settle(600)
    for step in CommandLine.arguments.dropFirst() {
        let start = turn
        print("-- step \(step), turn \(turn)")
        if step == "click" {
            let point = NSPoint(x: 200, y: hosting.bounds.height - 10)
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) else { continue }
                window.sendEvent(event)
            }
        } else if let offset = Double(step), let scroll = scrollViews(in: hosting).first {
            scroll.contentView.scroll(to: NSPoint(x: 0, y: offset))
            scroll.reflectScrolledClipView(scroll.contentView)
        }
        settle(500)
        print("-- end of step, \(turn - start) turns")
    }
    print("done")
}

MainActor.assumeIsolated { main() }
