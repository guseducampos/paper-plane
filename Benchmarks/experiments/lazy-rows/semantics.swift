import AppKit
import SwiftUI

enum Container: String {
    case lazyvstack, vstack, list, lazyvgrid, lazyhstack, form, listsection, table
}

enum DataKind: String {
    case range, rangecounted, identifiable, selfid
}

struct Event {
    enum Kind: String { case initRow, body, appear, disappear, taskStart, taskCancel, change, leaseMade, leaseReleased }
    let kind: Kind
    let raw: Int
    let serial: Int
}

enum Log {
    nonisolated(unsafe) static var events: [Event] = []
    nonisolated(unsafe) static var idReads = 0
    nonisolated(unsafe) static var hashes = 0
    nonisolated(unsafe) static var equalities = 0
    nonisolated(unsafe) static var serial = 0
    nonisolated(unsafe) static var lastSerial: [Int: Int] = [:]

    static func note(_ kind: Event.Kind, _ raw: Int, serial: Int = 0) {
        events.append(Event(kind: kind, raw: raw, serial: serial))
    }
}

final class Lease: ObservableObject {
    let raw: Int
    init(raw: Int) {
        self.raw = raw
        Log.note(.leaseMade, raw)
    }
    deinit {
        Log.note(.leaseReleased, raw)
    }
}

final class StateBox {
    let serial: Int
    init() {
        Log.serial += 1
        serial = Log.serial
    }
}

struct Item: Identifiable {
    let raw: Int
    var id: Int {
        Log.idReads += 1
        return raw
    }
}

struct HashedItem: Hashable {
    let raw: Int
    func hash(into hasher: inout Hasher) {
        Log.hashes += 1
        hasher.combine(raw)
    }
    static func == (lhs: HashedItem, rhs: HashedItem) -> Bool {
        Log.equalities += 1
        return lhs.raw == rhs.raw
    }
}

extension Int {
    var countedSelf: Int {
        Log.idReads += 1
        return self
    }
}

@Observable
final class Model {
    var count: Int
    var items: [Item]
    var hashedItems: [HashedItem]
    var tick = 0
    var counter = 0
    var scrollRequest = 0
    var scrollTarget = 0

    init(count: Int) {
        self.count = count
        items = (0..<count).map { Item(raw: $0) }
        hashedItems = (0..<count).map { HashedItem(raw: $0) }
    }
}

let arguments = CommandLine.arguments
let container = Container(rawValue: arguments.count > 1 ? arguments[1] : "lazyvstack") ?? .lazyvstack
let dataKind = DataKind(rawValue: arguments.count > 2 ? arguments[2] : "range") ?? .range
let rowCount = arguments.count > 3 ? Int(arguments[3]) ?? 1000 : 1000
let varyingHeights = arguments.contains("vary")
let readsTick = arguments.contains("tick")
let isHorizontal = container == .lazyhstack
let longSettle = Int(arguments.first(where: { $0.hasPrefix("settle=") })?.dropFirst(7) ?? "40") ?? 40
let longStride = CGFloat(Int(arguments.first(where: { $0.hasPrefix("by=") })?.dropFirst(3) ?? "2000") ?? 2000)
let longSteps = Int(arguments.first(where: { $0.hasPrefix("steps=") })?.dropFirst(6) ?? "100") ?? 100

func rowExtent(_ raw: Int) -> CGFloat {
    varyingHeights ? 24 + CGFloat(((raw % 4) + 4) % 4) * 16 : 30
}

struct Row: View {
    let raw: Int
    let model: Model
    @State private var box = StateBox()
    @StateObject private var lease: Lease

    init(raw: Int, model: Model) {
        self.raw = raw
        self.model = model
        _lease = StateObject(wrappedValue: Lease(raw: raw))
        Log.note(.initRow, raw)
    }

    var body: some View {
        Log.note(.body, raw, serial: box.serial)
        let label = readsTick ? "Row \(raw) s\(box.serial) t\(model.tick)" : "Row \(raw) s\(box.serial)"
        return Text(label)
            .frame(width: isHorizontal ? rowExtent(raw) * 3 : nil, height: isHorizontal ? 30 : rowExtent(raw))
            .onAppear { Log.note(.appear, raw) }
            .onDisappear { Log.note(.disappear, raw) }
            .onChange(of: model.tick) { Log.note(.change, raw) }
            .task {
                Log.note(.taskStart, raw)
                do {
                    try await Task.sleep(for: .seconds(100_000))
                } catch {
                    Log.note(.taskCancel, raw)
                }
            }
    }
}

struct Rows: View {
    let model: Model

    var body: some View {
        let _ = model.counter
        switch dataKind {
        case .range:
            ForEach(0..<model.count, id: \.self) { Row(raw: $0, model: model) }
        case .rangecounted:
            ForEach(0..<model.count, id: \.countedSelf) { Row(raw: $0, model: model) }
        case .identifiable:
            ForEach(model.items) { Row(raw: $0.raw, model: model) }
        case .selfid:
            ForEach(model.hashedItems, id: \.self) { Row(raw: $0.raw, model: model) }
        }
    }
}

struct TableRows: View {
    let model: Model

    var body: some View {
        Table(model.items) {
            TableColumn("Row") { item in Row(raw: item.raw, model: model) }
        }
    }
}

struct Scrolled: View {
    let model: Model

    var body: some View {
        switch container {
        case .lazyvstack:
            ScrollView { LazyVStack(spacing: 0) { Rows(model: model) } }
        case .vstack:
            ScrollView { VStack(spacing: 0) { Rows(model: model) } }
        case .list:
            List { Rows(model: model) }
        case .lazyvgrid:
            ScrollView { LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 0) { Rows(model: model) } }
        case .lazyhstack:
            ScrollView(.horizontal) { LazyHStack(spacing: 0) { Rows(model: model) } }
        case .form:
            Form { Section("Rows") { Rows(model: model) } }
        case .listsection:
            List { Section("Rows") { Rows(model: model) } }
        case .table:
            TableRows(model: model)
        }
    }
}

struct Root: View {
    let model: Model

    var body: some View {
        VStack(spacing: 0) {
            Text("Counter \(model.counter)").frame(height: 20)
            ScrollViewReader { proxy in
                Scrolled(model: model)
                    .onChange(of: model.scrollRequest) {
                        let anchor: UnitPoint = isHorizontal ? .leading : .top
                        if dataKind == .selfid {
                            proxy.scrollTo(HashedItem(raw: model.scrollTarget), anchor: anchor)
                        } else {
                            proxy.scrollTo(model.scrollTarget, anchor: anchor)
                        }
                    }
            }
        }
        .frame(width: 400, height: 520)
    }
}

@MainActor
func settle(_ milliseconds: Int) {
    let end = Date().addingTimeInterval(Double(milliseconds) / 1000)
    while Date() < end {
        RunLoop.main.run(mode: .default, before: end)
    }
}

func compressed(_ values: [Int]) -> String {
    let sorted = Array(Set(values)).sorted()
    guard !sorted.isEmpty else { return "-" }
    var parts: [String] = []
    var start = sorted[0]
    var previous = sorted[0]
    for value in sorted.dropFirst() {
        if value == previous + 1 {
            previous = value
            continue
        }
        parts.append(start == previous ? "\(start)" : "\(start)-\(previous)")
        start = value
        previous = value
    }
    parts.append(start == previous ? "\(start)" : "\(start)-\(previous)")
    let joined = parts.joined(separator: ",")
    return joined.count > 90 ? String(joined.prefix(90)) + "..." : joined
}

func scrollViews(in view: NSView) -> [NSScrollView] {
    var found: [NSScrollView] = []
    if let scroll = view as? NSScrollView { found.append(scroll) }
    for child in view.subviews { found += scrollViews(in: child) }
    return found
}

@MainActor
final class Driver {
    let model: Model
    var hosting: NSHostingView<Root>!
    var window: NSWindow!

    init(model: Model) {
        self.model = model
    }

    func show() {
        hosting = NSHostingView(rootView: Root(model: model))
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.animationBehavior = .none
        window.orderFrontRegardless()
        settle(800)
    }

    var scrollView: NSScrollView? {
        scrollViews(in: hosting).max { ($0.documentView?.frame.height ?? 0) * ($0.documentView?.frame.width ?? 0) < ($1.documentView?.frame.height ?? 0) * ($1.documentView?.frame.width ?? 0) }
    }

    func geometry() -> String {
        guard let scroll = scrollView, let document = scroll.documentView else { return "no scroll view" }
        let origin = scroll.contentView.bounds.origin
        let size = document.frame.size
        let knob = isHorizontal ? scroll.horizontalScroller?.knobProportion : scroll.verticalScroller?.knobProportion
        return String(format: "content %.0fx%.0f offset %.0f,%.0f knob %.4f", size.width, size.height, origin.x, origin.y, Double(knob ?? -1))
    }

    func scroll(to offset: CGFloat) {
        guard let scroll = scrollView else { return }
        let point = isHorizontal ? NSPoint(x: offset, y: scroll.contentView.bounds.origin.y) : NSPoint(x: scroll.contentView.bounds.origin.x, y: offset)
        scroll.contentView.scroll(to: point)
        scroll.reflectScrolledClipView(scroll.contentView)
        settle(arguments.contains("long") ? longSettle : 150)
    }

    func scrollBy(_ delta: CGFloat) {
        guard let view = scrollView else { return }
        let origin = view.contentView.bounds.origin
        scroll(to: (isHorizontal ? origin.x : origin.y) + delta)
    }

    func jump(to index: Int) {
        switch dataKind {
        case .range, .rangecounted: model.scrollTarget = index
        case .identifiable: model.scrollTarget = model.items[min(index, model.items.count - 1)].raw
        case .selfid: model.scrollTarget = model.hashedItems[min(index, model.hashedItems.count - 1)].raw
        }
        model.scrollRequest += 1
        settle(250)
    }

    func phase(_ name: String, _ action: () -> Void) {
        Log.events = []
        Log.idReads = 0
        Log.hashes = 0
        Log.equalities = 0
        let started = Log.serial
        action()
        report(name, statesMadeSince: started)
    }

    func report(_ name: String, statesMadeSince started: Int) {
        let events = Log.events
        func raws(_ kind: Event.Kind) -> [Int] { events.filter { $0.kind == kind }.map(\.raw) }
        var fresh: [Int] = []
        var kept: [Int] = []
        var reset: [Int] = []
        for event in events where event.kind == .body {
            if let previous = Log.lastSerial[event.raw] {
                if previous == event.serial { kept.append(event.raw) } else { reset.append(event.raw) }
            } else {
                fresh.append(event.raw)
            }
            Log.lastSerial[event.raw] = event.serial
        }
        let bodies = raws(.body)
        print("== \(name)")
        print("   inits \(raws(.initRow).count) [\(compressed(raws(.initRow)))]")
        print("   bodies \(bodies.count) [\(compressed(bodies))]")
        print("   state: first seen [\(compressed(fresh))] kept [\(compressed(kept))] reset [\(compressed(reset))]")
        print("   appear [\(compressed(raws(.appear)))] disappear [\(compressed(raws(.disappear)))]")
        print("   task start [\(compressed(raws(.taskStart)))] cancel [\(compressed(raws(.taskCancel)))] onChange [\(compressed(raws(.change)))]")
        print("   lease made [\(compressed(raws(.leaseMade)))] released [\(compressed(raws(.leaseReleased)))]")
        print("   id reads \(Log.idReads) hashes \(Log.hashes) == \(Log.equalities) boxes made \(Log.serial - started)")
        print("   \(geometry())")
    }

    func runLong() {
        phase("first frame") { show() }
        phase("scroll \(longSteps) steps of \(Int(longStride)) points") {
            for _ in 0..<longSteps { scrollBy(longStride) }
        }
        phase("shared tick changes far down") {
            model.tick += 1
            settle(300)
        }
        phase("scroll back to the top") { scroll(to: 0) }
        phase("shared tick changes at the top") {
            model.tick += 1
            settle(300)
        }
    }

    func run() {
        if arguments.contains("long") {
            runLong()
            return
        }
        phase("first frame") { show() }
        if arguments.contains("classes"), let scroll = scrollView {
            print("   scroll view \(type(of: scroll)) document \(type(of: scroll.documentView!))")
        }
        phase("nothing changes") { settle(200) }
        phase("parent counter changes (ForEach rebuilt with the same data)") {
            model.counter += 1
            settle(200)
        }
        phase("shared tick changes at the top") {
            model.tick += 1
            settle(200)
        }
        for step in 1...4 {
            phase("scroll by 250 points, step \(step)") { scrollBy(250) }
        }
        phase("shared tick changes after scrolling 1000 points") {
            model.tick += 1
            settle(200)
        }
        phase("scroll back to the top") { scroll(to: 0) }
        if !arguments.contains("nodata") { dataChanges() }
        phase("scroll to 3000 points") { scroll(to: 3000) }
        phase("scroll back to the top again") { scroll(to: 0) }
        let far = rowCount / 2
        phase("scrollTo the row at index \(far)") { jump(to: far) }
        phase("scroll by 250 after the jump") { scrollBy(250) }
        phase("scrollTo the row at index 0") { jump(to: 0) }
        phase("scrollTo the last row") { jump(to: rowCount - 1) }
        phase("scrollTo the row at index 0 again") { jump(to: 0) }
        phase("scroll by 250 after returning") { scrollBy(250) }
        phase("parent counter changes after the jumps") {
            model.counter += 1
            settle(200)
        }
    }

    func dataChanges() {
        switch dataKind {
        case .range, .rangecounted:
            phase("append one row (count + 1)") {
                model.count += 1
                settle(200)
            }
            phase("remove the last row (count - 1)") {
                model.count -= 1
                settle(200)
            }
            phase("append ten rows") {
                model.count += 10
                settle(200)
            }
        case .identifiable, .selfid:
            phase("insert a row at index 0") {
                mutate { $0.insert(-1, at: 0) }
            }
            phase("remove the row at index 0") {
                mutate { $0.remove(at: 0) }
            }
            phase("remove row 3") {
                mutate { $0.remove(at: 3) }
            }
            phase("move the last row to index 1") {
                mutate { $0.insert($0.removeLast(), at: 1) }
            }
            phase("move row 1 to index 5") {
                mutate { $0.insert($0.remove(at: 1), at: 5) }
            }
            phase("replace every row with new ids") {
                mutate { values in values = values.map { $0 + 1_000_000 } }
            }
            phase("insert a row far below the screen (index \(rowCount / 2))") {
                mutate { $0.insert(-2, at: rowCount / 2) }
            }
        }
    }

    func mutate(_ change: (inout [Int]) -> Void) {
        var raws = dataKind == .identifiable ? model.items.map(\.raw) : model.hashedItems.map(\.raw)
        change(&raws)
        if dataKind == .identifiable {
            model.items = raws.map { Item(raw: $0) }
        } else {
            model.hashedItems = raws.map { HashedItem(raw: $0) }
        }
        settle(200)
    }
}

@MainActor
func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    print("container \(container.rawValue) data \(dataKind.rawValue) rows \(rowCount)\(varyingHeights ? " varying heights" : "")\(readsTick ? " rows read tick" : "")")
    let driver = Driver(model: Model(count: rowCount))
    driver.run()
}

MainActor.assumeIsolated { main() }
