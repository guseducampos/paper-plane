import AppKit
import SwiftUI

struct BridgeRow {
    let index: Int
    let key: Int
}

struct BridgeRows: RandomAccessCollection {
    let lower: Int
    let count: Int
    let keys: [Int]?
    var startIndex: Int { 0 }
    var endIndex: Int { count }
    subscript(position: Int) -> BridgeRow { BridgeRow(index: position, key: keys?[position] ?? lower + position) }
}

@Observable
final class Model {
    var keys: [Int]?
    var count: Int
    var counter = 0
    var target = 0
    var jumps = 0

    init(count: Int, usesKeys: Bool) {
        self.count = count
        keys = usesKeys ? Array(0..<count) : nil
    }
}

struct Root: View {
    let model: Model

    var body: some View {
        VStack(spacing: 0) {
            Text("Counter \(model.counter)").frame(height: 20)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(BridgeRows(lower: 0, count: model.keys?.count ?? model.count, keys: model.keys), id: \.key) { row in
                            Text("Row \(row.key)").frame(height: 30)
                        }
                    }
                }
                .onChange(of: model.jumps) { proxy.scrollTo(model.target, anchor: .top) }
            }
        }
        .frame(width: 400, height: 520)
    }
}

func threadTime() -> Double {
    var time = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
    return Double(time.tv_sec) * 1000 + Double(time.tv_nsec) / 1_000_000
}

@MainActor
func settle(_ milliseconds: Int) {
    let end = Date().addingTimeInterval(Double(milliseconds) / 1000)
    while Date() < end {
        RunLoop.main.run(mode: .default, before: end)
    }
}

@MainActor
func measured(_ hosting: NSView, _ change: () -> Void) -> Double {
    let before = threadTime()
    change()
    hosting.layoutSubtreeIfNeeded()
    hosting.display()
    settle(150)
    return threadTime() - before
}

@MainActor
func run() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let arguments = CommandLine.arguments
    let count = arguments.count > 1 ? Int(arguments[1]) ?? 100_000 : 100_000
    let usesKeys = arguments.contains("keys")
    let model = Model(count: count, usesKeys: usesKeys)
    let hosting = NSHostingView(rootView: Root(model: model))
    let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
    window.contentView = hosting
    let first = measured(hosting) { window.orderFrontRegardless() }
    settle(300)
    let update = measured(hosting) { model.counter += 1 }
    let jump = measured(hosting) {
        model.target = count - 1
        model.jumps += 1
    }
    let back = measured(hosting) {
        model.target = 0
        model.jumps += 1
    }
    let removal = measured(hosting) {
        if usesKeys { model.keys?.remove(at: 0) } else { model.count -= 1 }
    }
    print(String(format: "%9d %@ first %8.1f update %7.1f scrollTo last %8.1f back %7.1f remove first %8.1f ms", count, usesKeys ? "keys " : "range", first, update, jump, back, removal))
    window.close()
}

MainActor.assumeIsolated { run() }
