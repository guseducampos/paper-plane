import SwiftUI
import UIKit

enum Container: String {
    case lazyvstack, vstack, list, lazyvgrid, lazyhstack, form, listsection
}

enum DataKind: String {
    case range, rangecounted, identifiable, selfid
}

struct Event {
    enum Kind: String { case initRow, body, appear, disappear, taskStart, taskCancel, change, leaseMade, leaseReleased, stateReleased }
    let kind: Kind
    let raw: Int
    let serial: Int
    let lease: Int
    let turn: Int
    let order: Int
}

struct Pair {
    let raw: Int
    let box: Int
    let lease: Int
}

enum Log {
    nonisolated(unsafe) static var events: [Event] = []
    nonisolated(unsafe) static var history: [Event] = []
    nonisolated(unsafe) static var idReads = 0
    nonisolated(unsafe) static var hashes = 0
    nonisolated(unsafe) static var equalities = 0
    nonisolated(unsafe) static var serial = 0
    nonisolated(unsafe) static var leaseSerial = 0
    nonisolated(unsafe) static var turn = 0
    nonisolated(unsafe) static var order = 0
    nonisolated(unsafe) static var lastSerial: [Int: Int] = [:]
    nonisolated(unsafe) static var adoptedBoxes: Set<Int> = []

    static func note(_ kind: Event.Kind, _ raw: Int, serial: Int = 0, lease: Int = 0) {
        order += 1
        let event = Event(kind: kind, raw: raw, serial: serial, lease: lease, turn: turn, order: order)
        events.append(event)
        history.append(event)
    }
}

final class Lease: ObservableObject {
    let raw: Int
    let serial: Int
    init(raw: Int) {
        self.raw = raw
        Log.leaseSerial += 1
        serial = Log.leaseSerial
        Log.note(.leaseMade, raw, lease: serial)
    }
    deinit {
        Log.note(.leaseReleased, raw, lease: serial)
    }
}

final class StateBox {
    let raw: Int
    let serial: Int
    init(raw: Int) {
        self.raw = raw
        Log.serial += 1
        serial = Log.serial
    }
    deinit {
        if Log.adoptedBoxes.contains(serial) {
            Log.note(.stateReleased, raw, serial: serial)
        }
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
    @State private var box: StateBox
    @StateObject private var lease: Lease

    init(raw: Int, model: Model) {
        self.raw = raw
        self.model = model
        _box = State(initialValue: StateBox(raw: raw))
        _lease = StateObject(wrappedValue: Lease(raw: raw))
        Log.note(.initRow, raw)
    }

    var body: some View {
        Log.adoptedBoxes.insert(box.serial)
        Log.note(.body, raw, serial: box.serial, lease: lease.serial)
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

@MainActor
func settle(_ milliseconds: Int) async {
    try? await Task.sleep(for: .milliseconds(milliseconds))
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

func scrollViews(in view: UIView) -> [UIScrollView] {
    var found: [UIScrollView] = []
    if let scroll = view as? UIScrollView { found.append(scroll) }
    for child in view.subviews { found += scrollViews(in: child) }
    return found
}

func mainThreadMilliseconds() -> Double {
    Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1_000_000
}

@MainActor
func installTurnCounter() {
    let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.afterWaiting.rawValue, true, 0) { _, _ in
        Log.turn += 1
    }
    CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
}

@MainActor
final class Driver {
    let model: Model

    init(model: Model) {
        self.model = model
    }

    var windows: [UIWindow] {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
    }

    var scrollView: UIScrollView? {
        windows.flatMap { scrollViews(in: $0) }.max { $0.contentSize.width * $0.contentSize.height < $1.contentSize.width * $1.contentSize.height }
    }

    func geometry() -> String {
        guard let scroll = scrollView else { return "no scroll view" }
        let size = scroll.contentSize
        let offset = scroll.contentOffset
        let inset = scroll.adjustedContentInset
        return String(format: "content %.0fx%.0f offset %.0f,%.0f inset %.0f,%.0f", size.width, size.height, offset.x, offset.y, inset.top, inset.left)
    }

    func scroll(to offset: CGFloat) async {
        guard let scroll = scrollView else { return }
        let inset = scroll.adjustedContentInset
        let point = isHorizontal ? CGPoint(x: offset - inset.left, y: scroll.contentOffset.y) : CGPoint(x: scroll.contentOffset.x, y: offset - inset.top)
        scroll.setContentOffset(point, animated: false)
        await settle(arguments.contains("long") ? longSettle : 150)
    }

    func scrollBy(_ delta: CGFloat) async {
        guard let view = scrollView else { return }
        let inset = view.adjustedContentInset
        let current = isHorizontal ? view.contentOffset.x + inset.left : view.contentOffset.y + inset.top
        await scroll(to: current + delta)
    }

    func jump(to index: Int) async {
        switch dataKind {
        case .range, .rangecounted: model.scrollTarget = index
        case .identifiable: model.scrollTarget = model.items[min(index, model.items.count - 1)].raw
        case .selfid: model.scrollTarget = model.hashedItems[min(index, model.hashedItems.count - 1)].raw
        }
        model.scrollRequest += 1
        await settle(250)
    }

    func phase(_ name: String, keepingEarlierEvents: Bool = false, _ action: () async -> Void) async {
        let started = keepingEarlierEvents ? 0 : Log.serial
        if !keepingEarlierEvents {
            Log.events = []
            Log.idReads = 0
            Log.hashes = 0
            Log.equalities = 0
        }
        let cpuStart = mainThreadMilliseconds()
        await action()
        let cpu = mainThreadMilliseconds() - cpuStart
        report(name, statesMadeSince: started, cpu: cpu)
    }

    func report(_ name: String, statesMadeSince started: Int, cpu: Double) {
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
        print("   lease made [\(compressed(raws(.leaseMade)))] released \(raws(.leaseReleased).count) [\(compressed(raws(.leaseReleased)))]")
        print("   state released \(raws(.stateReleased).count) [\(compressed(raws(.stateReleased)))]")
        print("   id reads \(Log.idReads) hashes \(Log.hashes) == \(Log.equalities) boxes made \(Log.serial - started)")
        print(String(format: "   main thread cpu %.1f ms", cpu))
        print("   \(geometry())")
    }

    func verdict() {
        var leaseOfBox: [Int: Int] = [:]
        var boxOfLease: [Int: Int] = [:]
        var pairingConflicts: [String] = []
        var leaseReleasedTurn: [Int: Int] = [:]
        var leaseReleasedOrder: [Int: Int] = [:]
        var boxReleasedTurn: [Int: Int] = [:]
        var boxReleasedOrder: [Int: Int] = [:]
        var currentPair: [Int: Pair] = [:]
        var releasedWhileKept: [String] = []
        var resetWithoutRelease: [String] = []
        for event in Log.history {
            switch event.kind {
            case .body:
                if let lease = leaseOfBox[event.serial], lease != event.lease {
                    pairingConflicts.append("row \(event.raw): box s\(event.serial) seen with lease l\(lease) and l\(event.lease)")
                }
                if let box = boxOfLease[event.lease], box != event.serial {
                    pairingConflicts.append("row \(event.raw): lease l\(event.lease) seen with box s\(box) and s\(event.serial)")
                }
                leaseOfBox[event.serial] = event.lease
                boxOfLease[event.lease] = event.serial
                if let previous = currentPair[event.raw] {
                    if previous.box == event.serial, leaseReleasedTurn[previous.lease] != nil {
                        releasedWhileKept.append("row \(event.raw): body with kept box s\(event.serial) after lease l\(previous.lease) was released")
                    }
                    if previous.box != event.serial, leaseReleasedTurn[previous.lease] == nil {
                        resetWithoutRelease.append("row \(event.raw): fresh box s\(event.serial) while lease l\(previous.lease) of box s\(previous.box) is alive")
                    }
                }
                currentPair[event.raw] = Pair(raw: event.raw, box: event.serial, lease: event.lease)
            case .leaseReleased:
                leaseReleasedTurn[event.lease] = event.turn
                leaseReleasedOrder[event.lease] = event.order
            case .stateReleased:
                boxReleasedTurn[event.serial] = event.turn
                boxReleasedOrder[event.serial] = event.order
            default:
                break
            }
        }
        var releaseMismatches: [String] = []
        var largestGap = 0
        for (box, lease) in leaseOfBox.sorted(by: { $0.key < $1.key }) {
            switch (boxReleasedTurn[box], leaseReleasedTurn[lease]) {
            case let (boxTurn?, leaseTurn?):
                if boxTurn != leaseTurn {
                    releaseMismatches.append("box s\(box) released in turn \(boxTurn), lease l\(lease) in turn \(leaseTurn)")
                }
                largestGap = max(largestGap, abs((boxReleasedOrder[box] ?? 0) - (leaseReleasedOrder[lease] ?? 0)))
            case (_?, nil):
                releaseMismatches.append("box s\(box) released, lease l\(lease) still alive")
            case (nil, _?):
                releaseMismatches.append("lease l\(lease) released, box s\(box) still alive")
            case (nil, nil):
                break
            }
        }
        let leasesMade = Log.history.filter { $0.kind == .leaseMade }.count
        let leasesReleased = leaseReleasedTurn.count
        print("== verdict")
        print("   pairs \(leaseOfBox.count) leases made \(leasesMade) released \(leasesReleased) states released \(boxReleasedTurn.count)")
        print("   lease released while state kept: \(releasedWhileKept.count)")
        print("   state reset while lease alive: \(resetWithoutRelease.count)")
        print("   box and lease pairing conflicts: \(pairingConflicts.count)")
        print("   box and lease released in different turns or only one released: \(releaseMismatches.count), largest event gap between the two releases \(largestGap)")
        for line in (releasedWhileKept + resetWithoutRelease + pairingConflicts + releaseMismatches).prefix(20) {
            print("   ! \(line)")
        }
    }

    func runLong() async {
        await phase("first frame", keepingEarlierEvents: true) { await settle(800) }
        await phase("scroll \(longSteps) steps of \(Int(longStride)) points") {
            for _ in 0..<longSteps { await scrollBy(longStride) }
        }
        await phase("shared tick changes far down") {
            model.tick += 1
            await settle(300)
        }
        await phase("scroll back to the top") { await scroll(to: 0) }
        await phase("shared tick changes at the top") {
            model.tick += 1
            await settle(300)
        }
    }

    func run() async {
        print("container \(container.rawValue) data \(dataKind.rawValue) rows \(rowCount)\(varyingHeights ? " varying heights" : "")\(readsTick ? " rows read tick" : "")")
        if arguments.contains("long") {
            await runLong()
        } else {
            await runStandard()
        }
        verdict()
        print("done")
        exit(0)
    }

    func runStandard() async {
        await phase("first frame", keepingEarlierEvents: true) { await settle(800) }
        if arguments.contains("classes"), let scroll = scrollView {
            print("   scroll view \(type(of: scroll))")
        }
        await phase("nothing changes") { await settle(200) }
        await phase("parent counter changes (ForEach rebuilt with the same data)") {
            model.counter += 1
            await settle(200)
        }
        await phase("shared tick changes at the top") {
            model.tick += 1
            await settle(200)
        }
        for step in 1...4 {
            await phase("scroll by 250 points, step \(step)") { await scrollBy(250) }
        }
        await phase("shared tick changes after scrolling 1000 points") {
            model.tick += 1
            await settle(200)
        }
        await phase("scroll back to the top") { await scroll(to: 0) }
        if !arguments.contains("nodata") { await dataChanges() }
        await phase("scroll to 3000 points") { await scroll(to: 3000) }
        await phase("scroll back to the top again") { await scroll(to: 0) }
        let far = rowCount / 2
        await phase("scrollTo the row at index \(far)") { await jump(to: far) }
        await phase("scroll by 250 after the jump") { await scrollBy(250) }
        await phase("scrollTo the row at index 0") { await jump(to: 0) }
        await phase("scrollTo the last row") { await jump(to: rowCount - 1) }
        await phase("scrollTo the row at index 0 again") { await jump(to: 0) }
        await phase("scroll by 250 after returning") { await scrollBy(250) }
        await phase("parent counter changes after the jumps") {
            model.counter += 1
            await settle(200)
        }
        if arguments.contains("cost") { await measureCost() }
    }

    func measureCost() async {
        var updates: [Double] = []
        for _ in 0..<12 {
            let start = mainThreadMilliseconds()
            model.counter += 1
            await settle(120)
            updates.append(mainThreadMilliseconds() - start)
        }
        let sorted = updates.sorted()
        print(String(format: "== cost: counter update main thread cpu median %.2f ms, min %.2f, max %.2f", sorted[sorted.count / 2], sorted[0], sorted[sorted.count - 1]))
    }

    func dataChanges() async {
        switch dataKind {
        case .range, .rangecounted:
            await phase("append one row (count + 1)") {
                model.count += 1
                await settle(200)
            }
            await phase("remove the last row (count - 1)") {
                model.count -= 1
                await settle(200)
            }
            await phase("append ten rows") {
                model.count += 10
                await settle(200)
            }
        case .identifiable, .selfid:
            await phase("insert a row at index 0") {
                await mutate { $0.insert(-1, at: 0) }
            }
            await phase("remove the row at index 0") {
                await mutate { $0.remove(at: 0) }
            }
            await phase("remove row 3") {
                await mutate { $0.remove(at: 3) }
            }
            await phase("move the last row to index 1") {
                await mutate { $0.insert($0.removeLast(), at: 1) }
            }
            await phase("move row 1 to index 5") {
                await mutate { $0.insert($0.remove(at: 1), at: 5) }
            }
            await phase("replace every row with new ids") {
                await mutate { values in values = values.map { $0 + 1_000_000 } }
            }
            await phase("insert a row far below the screen (index \(rowCount / 2))") {
                await mutate { $0.insert(-2, at: rowCount / 2) }
            }
        }
    }

    func mutate(_ change: (inout [Int]) -> Void) async {
        var raws = dataKind == .identifiable ? model.items.map(\.raw) : model.hashedItems.map(\.raw)
        change(&raws)
        if dataKind == .identifiable {
            model.items = raws.map { Item(raw: $0) }
        } else {
            model.hashedItems = raws.map { HashedItem(raw: $0) }
        }
        await settle(200)
    }
}

@MainActor
var driverStarted = false

@main
struct SemanticsApp: App {
    @State private var model = Model(count: rowCount)

    init() {
        setvbuf(stdout, nil, _IONBF, 0)
    }

    var body: some Scene {
        WindowGroup {
            Root(model: model)
                .onAppear {
                    guard !driverStarted else { return }
                    driverStarted = true
                    installTurnCounter()
                    let driver = Driver(model: model)
                    Task { await driver.run() }
                }
        }
    }
}
