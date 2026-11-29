import AppKit
import SwiftUI

let arguments = Array(CommandLine.arguments.dropFirst())

enum Built {
    nonisolated(unsafe) static var rows: [Int] = []
}

@Observable
final class Jumps {
    var target = 0
    var count = 0

    func jump(to row: Int) {
        target = row
        count += 1
    }
}

@Observable
final class Seen {
    var shown: Set<Int> = []
    var appeared = 0
}

struct TallRow: View {
    let number: Int
    let seen: Seen?

    var body: some View {
        let _ = Built.rows.append(number)
        Text("Row \(number)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 24 + CGFloat(number % 4) * 16)
            .background(number % 2 == 0 ? Color.gray.opacity(0.2) : Color.clear)
            .onAppear {
                guard let seen else { return }
                seen.shown.insert(number)
                seen.appeared += 1
            }
    }
}

struct VaryingList: View {
    let jumps: Jumps
    let seen: Seen?

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                Text(seen.map { "shown \($0.shown.count) rows, \($0.appeared) appeared" } ?? "Jumps \(jumps.count) to \(jumps.target)")
                    .font(.caption)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<4000, id: \.self) { number in
                            TallRow(number: number, seen: seen)
                        }
                    }
                }
                .frame(height: 220)
            }
            .onChange(of: jumps.count) {
                proxy.scrollTo(jumps.target, anchor: .top)
            }
        }
        .frame(width: 300)
    }
}

struct ToggleRow: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Toggle("On", isOn: $isOn)
        }
        .frame(height: 30)
    }
}

struct ToggleList: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \.self) { number in
                    ToggleRow(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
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
final class Host {
    let window: NSWindow
    let hosting: NSView

    init<Content: View>(_ content: Content) {
        let hosting = NSHostingView(rootView: content)
        let size = hosting.fittingSize
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.contentView = hosting
        window.orderFrontRegardless()
        self.hosting = hosting
        settle(400)
    }

    var scroll: NSScrollView? {
        scrollViews(in: hosting).first
    }

    func scroll(to y: CGFloat) {
        guard let scroll else { return }
        scroll.contentView.scroll(to: NSPoint(x: 0, y: y))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    func close() {
        window.orderOut(nil)
        window.contentView = nil
        window.close()
        settle(500)
    }
}

func ranges(_ rows: [Int]) -> String {
    var parts: [String] = []
    var start: Int?
    var last: Int?
    for row in rows {
        if let current = last, row == current + 1 {
            last = row
            continue
        }
        if let start, let last { parts.append(start == last ? "\(start)" : "\(start)-\(last)") }
        start = row
        last = row
    }
    if let start, let last { parts.append(start == last ? "\(start)" : "\(start)-\(last)") }
    return parts.joined(separator: " ")
}

@MainActor
func report(_ host: Host, _ name: String) {
    let built = ranges(Built.rows)
    Built.rows = []
    guard let scroll = host.scroll else {
        print("\(name): no scroll view")
        return
    }
    let origin = scroll.contentView.bounds.origin.y
    let height = scroll.documentView?.frame.height ?? -1
    print("\(name): bodies \(built) | offset \(origin) content \(height)")
}

@MainActor
func runVaryingJumps(writes: Bool) {
    let jumps = Jumps()
    let host = Host(VaryingList(jumps: jumps, seen: writes ? Seen() : nil))
    report(host, "  first frame")
    for (name, row) in [("Far", 2500), ("Last", 3999), ("Top", 0)] {
        jumps.jump(to: row)
        settle(600)
        report(host, "  \(name)")
    }
    host.close()
}

@MainActor
func runToggleScrolls() {
    let host = Host(ToggleList())
    for step in 1...15 {
        host.scroll(to: CGFloat(step) * 600)
        settle(150)
    }
    host.scroll(to: 0)
    settle(300)
    Built.rows = []
    host.close()
}

@MainActor
func run() {
    setvbuf(stdout, nil, _IOLBF, 0)
    NSApplication.shared.setActivationPolicy(.accessory)
    let plan = arguments.isEmpty ? ["jumps"] : arguments
    for (index, step) in plan.enumerated() {
        print("program \(index + 1): \(step)")
        switch step {
        case "jumps": runVaryingJumps(writes: false)
        case "writes": runVaryingJumps(writes: true)
        case "toggles": runToggleScrolls()
        default: print("unknown program \(step)")
        }
    }
    print("done")
}

MainActor.assumeIsolated { run() }
