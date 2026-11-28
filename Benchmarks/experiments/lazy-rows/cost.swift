import AppKit
import SwiftUI

enum Container: String {
    case lazyvstack, vstack, list, lazyvgrid, lazyhstack, form, table
}

enum DataKind: String {
    case range, identifiable, bridgekeys
}

struct BridgeRow {
    let index: Int
    let key: Int
}

struct BridgeRows: RandomAccessCollection {
    let keys: [Int]
    var startIndex: Int { 0 }
    var endIndex: Int { keys.count }
    subscript(position: Int) -> BridgeRow { BridgeRow(index: position, key: keys[position]) }
}

struct Item: Identifiable {
    let id: Int
}

@Observable
final class Model {
    var counter = 0
    var count: Int
    var items: [Item]
    var keys: [Int]

    init(count: Int) {
        self.count = count
        items = (0..<count).map { Item(id: $0) }
        keys = Array(0..<count)
    }
}

let arguments = CommandLine.arguments
let container = Container(rawValue: arguments.count > 1 ? arguments[1] : "lazyvstack") ?? .lazyvstack
let dataKind = DataKind(rawValue: arguments.count > 2 ? arguments[2] : "range") ?? .range
let rowCount = arguments.count > 3 ? Int(arguments[3]) ?? 1000 : 1000
let isHorizontal = container == .lazyhstack

struct Row: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
                .font(.headline)
            Spacer()
            Toggle("Done", isOn: $isOn)
            if isOn {
                Text("Done")
                    .foregroundStyle(.green)
            } else {
                Text("Open")
                    .foregroundStyle(.blue)
            }
        }
        .padding(4)
        .frame(width: isHorizontal ? 240 : nil)
    }
}

struct Rows: View {
    let model: Model

    var body: some View {
        switch dataKind {
        case .range:
            ForEach(0..<model.count, id: \.self) { Row(number: $0) }
        case .identifiable:
            ForEach(model.items) { Row(number: $0.id) }
        case .bridgekeys:
            ForEach(BridgeRows(keys: model.keys), id: \.key) { Row(number: $0.key) }
        }
    }
}

struct Root: View {
    let model: Model

    var body: some View {
        VStack(spacing: 0) {
            Text("Counter \(model.counter)").frame(height: 20)
            switch container {
            case .lazyvstack:
                ScrollView { LazyVStack(spacing: 0) { CounterReadingRows(model: model) } }
            case .vstack:
                ScrollView { VStack(spacing: 0) { CounterReadingRows(model: model) } }
            case .list:
                List { CounterReadingRows(model: model) }
            case .lazyvgrid:
                ScrollView { LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0) { CounterReadingRows(model: model) } }
            case .lazyhstack:
                ScrollView(.horizontal) { LazyHStack(spacing: 0) { CounterReadingRows(model: model) } }
            case .form:
                Form { CounterReadingRows(model: model) }
            case .table:
                Table(model.items) { TableColumn("Row") { item in Row(number: item.id) } }
            }
        }
        .frame(width: 400, height: 520)
    }
}

struct CounterReadingRows: View {
    let model: Model

    var body: some View {
        let _ = model.counter
        Rows(model: model)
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

func scrollViews(in view: NSView) -> [NSScrollView] {
    var found: [NSScrollView] = []
    if let scroll = view as? NSScrollView { found.append(scroll) }
    for child in view.subviews { found += scrollViews(in: child) }
    return found
}

func median(_ samples: [Double]) -> (Double, Double, Double) {
    let sorted = samples.sorted()
    return (sorted[sorted.count / 2], sorted.first ?? 0, sorted.last ?? 0)
}

@MainActor
func run() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let warmUp = NSHostingView(rootView: VStack { Text("Warm up"); Toggle("On", isOn: .constant(true)); List { Text("Row") } })
    let warmUpWindow = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 200, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
    warmUpWindow.contentView = warmUp
    warmUpWindow.orderFrontRegardless()
    settle(300)
    warmUpWindow.close()
    let model = Model(count: rowCount)
    let firstStart = threadTime()
    let wallStart = Date()
    let hosting = NSHostingView(rootView: Root(model: model))
    let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
    window.contentView = hosting
    window.animationBehavior = .none
    window.orderFrontRegardless()
    hosting.layoutSubtreeIfNeeded()
    hosting.display()
    let firstFrame = threadTime() - firstStart
    let firstWall = Date().timeIntervalSince(wallStart) * 1000
    settle(600)

    var updates: [Double] = []
    for step in 0..<14 {
        let before = threadTime()
        model.counter += 1
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        settle(100)
        if step >= 2 { updates.append(threadTime() - before) }
    }
    var inserts: [Double] = []
    for step in 0..<10 {
        let before = threadTime()
        if dataKind == .identifiable {
            model.items.insert(Item(id: -1 - step), at: 0)
        } else if dataKind == .bridgekeys {
            model.keys.insert(-1 - step, at: 0)
        } else {
            model.count += 1
        }
        hosting.layoutSubtreeIfNeeded()
        hosting.display()
        settle(100)
        if step >= 2 { inserts.append(threadTime() - before) }
    }
    var idle: [Double] = []
    for _ in 0..<6 {
        let before = threadTime()
        settle(100)
        idle.append(threadTime() - before)
    }

    var scrolls: [Double] = []
    if let scroll = scrollViews(in: hosting).max(by: { ($0.documentView?.frame.height ?? 0) * ($0.documentView?.frame.width ?? 0) < ($1.documentView?.frame.height ?? 0) * ($1.documentView?.frame.width ?? 0) }) {
        for step in 1...10 {
            let before = threadTime()
            let offset = CGFloat(step) * 500
            scroll.contentView.scroll(to: isHorizontal ? NSPoint(x: offset, y: 0) : NSPoint(x: 0, y: offset))
            scroll.reflectScrolledClipView(scroll.contentView)
            hosting.layoutSubtreeIfNeeded()
            hosting.display()
            settle(100)
            scrolls.append(threadTime() - before)
        }
    }
    let (update, updateLow, updateHigh) = median(updates)
    let (rest, _, _) = median(idle)
    let (insert, _, _) = median(inserts)
    let scrollText: String
    if scrolls.isEmpty {
        scrollText = "no scroll view"
    } else {
        let (scrollMedian, scrollLow, scrollHigh) = median(scrolls)
        scrollText = String(format: "scroll 500pt %6.2f ms (%.2f-%.2f)", scrollMedian, scrollLow, scrollHigh)
    }
    print(String(format: "%-10@ %-12@ %7d  first frame %8.1f ms cpu %8.1f ms wall  update %7.2f ms (%.2f-%.2f)  insert %7.2f ms  idle %.2f  %@",
                 container.rawValue as NSString, dataKind.rawValue as NSString, rowCount, firstFrame, firstWall, update, updateLow, updateHigh, insert, rest, scrollText as NSString))
    window.close()
}

MainActor.assumeIsolated { run() }
