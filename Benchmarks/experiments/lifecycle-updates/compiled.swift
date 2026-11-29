#if os(macOS)
import AppKit
#endif
import SwiftUI

let arguments = Array(CommandLine.arguments.dropFirst())
let mode = arguments.first ?? "appear"

func option(_ name: String) -> Bool {
    arguments.contains(name)
}

func number(_ name: String, _ fallback: Int) -> Int {
    for argument in arguments where argument.hasPrefix(name + "=") {
        return Int(argument.dropFirst(name.count + 1)) ?? fallback
    }
    return fallback
}

enum Turns {
    nonisolated(unsafe) static var turn = 0
    nonisolated(unsafe) static var logged = false
    nonisolated(unsafe) static var quiet = false
}

func log(_ text: String) {
    guard !Turns.quiet else { return }
    print("t\(Turns.turn) \(text)")
    Turns.logged = true
}

func observeTurns() {
    let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, CFIndex.max) { _, _ in
        if Turns.logged {
            print("t\(Turns.turn) -- turn ends")
            Turns.logged = false
        }
        Turns.turn += 1
    }
    CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
}

@Observable
final class Gate {
    var show = false
    var buttonFrame = CGRect.zero
}

@Observable
final class Counter {
    var count = 0
}

nonisolated(unsafe) let gate = Gate()
let rowCount = number("rows", 17)

struct StateRows: View {
    @State private var count = 0

    var body: some View {
        let _ = log("body count=\(count)")
        VStack(spacing: 0) {
            Text("count \(count)")
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index) sees \(count)")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in log("onChange \(old)->\(new)") }
    }
}

struct ObservableRows: View {
    @State private var counter = Counter()

    var body: some View {
        let _ = log("body count=\(counter.count)")
        VStack(spacing: 0) {
            Text("count \(counter.count)")
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index) sees \(counter.count)")
                            counter.count += 1
                        }
                }
            }
        }
        .onChange(of: counter.count) { old, new in log("onChange \(old)->\(new)") }
    }
}

struct TaskRows: View {
    @State private var count = 0
    @State private var started = 0

    var body: some View {
        let _ = log("body count=\(count) started=\(started)")
        VStack(spacing: 0) {
            Text("count \(count) started \(started)")
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index)")
                            count += 1
                        }
                        .task {
                            log("task \(index) starts sees count=\(count)")
                            started += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in log("onChange count \(old)->\(new)") }
        .onChange(of: started) { old, new in log("onChange started \(old)->\(new)") }
    }
}

struct ScrollRows: View {
    @State private var appeared = 0
    @State private var disappeared = 0

    var body: some View {
        let _ = log("body appeared=\(appeared) disappeared=\(disappeared)")
        VStack(spacing: 0) {
            Text("appeared \(appeared) disappeared \(disappeared)")
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<1000, id: \.self) { index in
                        Text("row \(index)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 30)
                            .onAppear {
                                log("appear \(index)")
                                appeared += 1
                            }
                            .onDisappear {
                                log("disappear \(index)")
                                disappeared += 1
                            }
                    }
                }
            }
            .frame(height: 300)
        }
        .onChange(of: appeared) { old, new in log("onChange appeared \(old)->\(new)") }
        .onChange(of: disappeared) { old, new in log("onChange disappeared \(old)->\(new)") }
    }
}

struct ChangeWritesRows: View {
    @State private var count = 0
    @State private var echo = 0

    var body: some View {
        let _ = log("body count=\(count) echo=\(echo)")
        VStack(spacing: 0) {
            Text("count \(count) echo \(echo)")
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index)")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in
            log("onChange count \(old)->\(new), writes echo")
            echo = new * 10
        }
        .onChange(of: echo) { old, new in log("onChange echo \(old)->\(new)") }
    }
}

struct GeometryRows: View {
    @State private var count = 0

    var body: some View {
        let _ = log("body count=\(count)")
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let _ = log("reader content height=\(proxy.size.height)")
                Text("height \(proxy.size.height)")
                    .onChange(of: proxy.size.height) { old, new in log("reader onChange \(old)->\(new)") }
            }
            .frame(height: CGFloat(20 + count))
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index)")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in log("onChange \(old)->\(new)") }
    }
}

struct ClickRows: View {
    @State private var shows = false
    @State private var count = 0

    var body: some View {
        let _ = log("body shows=\(shows) count=\(count)")
        VStack(spacing: 0) {
            Button("Show") {
                log("action")
                shows = true
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { gate.buttonFrame = $0 }
            Text("count \(count)")
            if shows {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index)")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: shows) { old, new in log("onChange shows \(old)->\(new)") }
        .onChange(of: count) { old, new in log("onChange count \(old)->\(new)") }
    }
}

struct AnimatedRows: View {
    @State private var count = 0

    func isAnimated(_ index: Int) -> Bool {
        option("block") ? index >= rowCount / 2 : index % 2 == 1
    }

    var body: some View {
        let _ = log("body count=\(count)")
        VStack(spacing: 0) {
            Text("count \(count)")
            if gate.show {
                ForEach(0..<rowCount, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            log("appear \(index)\(isAnimated(index) ? " animated" : "")")
                            guard !option("oneaction") else { return }
                            if isAnimated(index) {
                                if option("distinct") {
                                    withAnimation(.linear(duration: 0.1 + Double(index) / 100)) { count += 1 }
                                } else {
                                    withAnimation(.linear(duration: 0.2)) { count += 1 }
                                }
                            } else {
                                count += 1
                            }
                        }
                }
            }
        }
        .onChange(of: count) { old, new in log("onChange \(old)->\(new)") }
        .onChange(of: gate.show) {
            guard option("oneaction") else { return }
            log("one action writes \(rowCount) times")
            for index in 0..<rowCount {
                if isAnimated(index) {
                    withAnimation(.linear(duration: 0.2)) { count += 1 }
                } else {
                    count += 1
                }
            }
        }
    }
}

struct ChainRows: View {
    @State private var level = 0
    let levels = number("levels", 30)
    let width = number("width", 1)

    var body: some View {
        let _ = log("body level=\(level)")
        VStack(spacing: 0) {
            Text("level \(level)")
            if gate.show {
                ForEach(0..<min(level + 1, levels), id: \.self) { depth in
                    HStack(spacing: 0) {
                        ForEach(0..<width, id: \.self) { column in
                            Text("\(depth).\(column)")
                                .frame(width: 8, height: 4)
                                .onAppear {
                                    log("appear \(depth).\(column) sees level=\(level)")
                                    if column == 0 { level = max(level, depth + 1) }
                                }
                        }
                    }
                }
            }
        }
        .onChange(of: level) { old, new in log("onChange \(old)->\(new)") }
    }
}


enum RowCounts {
    nonisolated(unsafe) static var live = 0
    nonisolated(unsafe) static var made = 0
    nonisolated(unsafe) static var sizings = 0
    nonisolated(unsafe) static var placements = 0
    nonisolated(unsafe) static var bodies = 0
    nonisolated(unsafe) static var appears = 0
}

final class RowLease: ObservableObject {
    init() {
        RowCounts.live += 1
        RowCounts.made += 1
    }

    deinit {
        RowCounts.live -= 1
    }
}

struct RowRecorder: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        RowCounts.sizings += 1
        return subviews.first?.sizeThatFits(proposal) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        RowCounts.placements += 1
        subviews.first?.place(at: bounds.origin, proposal: proposal)
    }
}

@Observable
final class Returns {
    var kept: Set<Int> = []
    var fresh = 0

    var summary: String {
        let sorted = kept.sorted()
        return "kept \(sorted.first ?? -1) to \(sorted.last ?? -1), \(kept.count) rows, \(fresh) fresh"
    }
}

struct CacheRow: View {
    let number: Int
    let returns: Returns
    @State private var seen = false
    @StateObject private var lease = RowLease()

    var body: some View {
        RowRecorder {
            Text("Row \(number)")
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 30)
                .onAppear {
                    RowCounts.appears += 1
                    guard !option("nowrites") else { return }
                    if seen {
                        returns.kept.insert(number)
                    } else {
                        returns.fresh += 1
                    }
                    seen = true
                }
        }
    }
}

struct CacheRows: View {
    @State private var returns = Returns()

    var body: some View {
        let _ = RowCounts.bodies += 1
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            ScrollView {
                if option("anystack") {
                    AnyView(cacheStack)
                } else if option("directinner") {
                    LazyVStack(spacing: 0) {
                        StableRows(changing: returns.fresh, returns: returns)
                    }
                } else if option("directswitch") {
                    LazyVStack(spacing: 0) {
                        CountSwitch(changing: returns.fresh, returns: returns)
                    }
                } else if option("directswitchreads") {
                    LazyVStack(spacing: 0) {
                        CountSwitch(changing: -1, returns: returns)
                    }
                } else if option("directswitcheq") {
                    LazyVStack(spacing: 0) {
                        CountSwitch(changing: returns.fresh, returns: returns, equatable: true)
                    }
                } else if option("indexedeq") {
                    LazyVStack(spacing: 0) {
                        IndexedEquatable(changing: [returns.fresh], returns: returns)
                    }
                } else if option("tensiblings") {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<10, id: \.self) { index in
                            Color.clear.frame(height: CGFloat(index % 2))
                        }
                        ForEach(0..<5000, id: \.self) { number in
                            CacheRow(number: number, returns: returns)
                        }
                    }
                } else if option("directslot") {
                    LazyVStack(spacing: 0) {
                        HolderSlot(changing: returns.fresh, returns: returns)
                    }
                } else {
                    cacheStack
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
        .onAppear { cacheReturns = returns }
    }

    var cacheStack: some View {
        LazyVStack(spacing: 0) {
            if let wrap = wrapping() {
                wrappedRows(wrap)
            } else if option("custom") {
                ForEach(NumberCollection(count: 5000, tag: option("sametag") ? 0 : returns.fresh, stores: !option("nostorage")), id: \.self) { number in
                    CacheRow(number: number, returns: returns)
                }
            } else if option("twocaptures") {
                let extra = option("samecapture") ? 7 : returns.fresh
                ForEach(0..<5000, id: \.self) { number in
                    CacheRow(number: number + extra * 0, returns: returns)
                }
            } else if option("boxedcapture") {
                let box = CaptureBox(returns: returns, site: 3)
                ForEach(0..<5000, id: \.self) { number in
                    CacheRow(number: number + box.site * 0, returns: box.returns)
                }
            } else if option("conditionalrow") {
                ForEach(0..<5000, id: \.self) { number in
                    conditionalRow(number)
                }
            } else {
                ForEach(0..<5000, id: \.self) { number in
                    CacheRow(number: number, returns: returns)
                }
            }
        }
    }

    @ViewBuilder
    func wrappedRows(_ wrap: String) -> some View {
        let changing = returns.fresh
        switch wrap {
        case "inner": StableRows(changing: changing, returns: returns)
        case "innerstable": StableRows(changing: 0, returns: returns)
        case "innerstore": StoreRows(changing: changing, returns: returns, unary: false)
        case "innerstoreunary": StoreRows(changing: changing, returns: returns, unary: true)
        case "slotstore": StoreSlot(changing: changing, returns: returns)
        case "innerreads": StableRows(changing: -1, returns: returns)
        case "slot": EquatableSlot(changing: changing, returns: returns, erases: false)
        case "slotany": EquatableSlot(changing: changing, returns: returns, erases: true)
        case "slots": FixedSlots(changing: [changing], returns: returns)
        case "indexed": IndexedSlots(changing: [changing], returns: returns)
        case "indexedstable": IndexedSlots(changing: [0], returns: returns)
        default: Text("unknown wrap \(wrap)")
        }
    }

    @ViewBuilder
    func conditionalRow(_ number: Int) -> some View {
        if option("anyrow") {
            AnyView(CacheRow(number: number, returns: returns))
        } else {
            CacheRow(number: number, returns: returns)
        }
    }
}

func wrapping() -> String? {
    arguments.first { $0.hasPrefix("wrap=") }.map { String($0.dropFirst(5)) }
}

struct StableRows: View {
    let changing: Int
    let returns: Returns

    var body: some View {
        let returns = returns
        let _ = changing == -1 ? returns.fresh : 0
        ForEach(0..<5000, id: \.self) { number in
            CacheRow(number: number, returns: returns)
        }
    }
}

final class RowsStore: ObservableObject {
    var latest = 0
}

struct StoreRows: View {
    let changing: Int
    let returns: Returns
    let unary: Bool
    @StateObject private var store = RowsStore()

    var body: some View {
        let returns = returns
        let store = store
        let _ = store.latest = changing
        if unary {
            ForEach(0..<5000, id: \.self) { number in
                _UnaryViewAdaptor(CacheRow(number: number + store.latest * 0, returns: returns))
            }
        } else {
            ForEach(0..<5000, id: \.self) { number in
                CacheRow(number: number + store.latest * 0, returns: returns)
            }
        }
    }
}

struct StoreSlot: View, Equatable {
    let changing: Int
    let returns: Returns

    var body: some View {
        AnyView(StoreRows(changing: changing, returns: returns, unary: true))
    }

    nonisolated static func == (lhs: StoreSlot, rhs: StoreSlot) -> Bool {
        lhs.changing == rhs.changing
    }
}

struct EquatableSlot: View, Equatable {
    let changing: Int
    let returns: Returns
    let erases: Bool

    var body: some View {
        if erases {
            AnyView(StableRows(changing: changing, returns: returns))
        } else {
            StableRows(changing: changing, returns: returns)
        }
    }

    nonisolated static func == (lhs: EquatableSlot, rhs: EquatableSlot) -> Bool {
        lhs.changing == rhs.changing && lhs.erases == rhs.erases
    }
}

struct CountSwitch: View {
    let changing: Int
    let returns: Returns
    var equatable = false

    var body: some View {
        switch arguments.count {
        case 0: EmptyView()
        case 1: EquatableRows(changing: changing, returns: returns)
        default:
            if equatable {
                EquatableRows(changing: changing, returns: returns)
            } else {
                StableRows(changing: changing, returns: returns)
            }
        }
    }
}

struct EquatableRows: View, Equatable {
    let changing: Int
    let returns: Returns

    var body: some View {
        StableRows(changing: 0, returns: returns)
    }

    nonisolated static func == (lhs: EquatableRows, rhs: EquatableRows) -> Bool {
        true
    }
}

struct IndexedEquatable: View {
    let changing: [Int]
    let returns: Returns

    var body: some View {
        ForEach(changing.indices, id: \.self) { index in
            EquatableRows(changing: changing[index], returns: returns)
        }
    }
}

struct HolderSlot: View {
    let changing: Int
    let returns: Returns

    var body: some View {
        StableRows(changing: changing, returns: returns)
    }
}

struct FixedSlots: View {
    let changing: [Int]
    let returns: Returns

    var body: some View {
        switch changing.count {
        case 0: EmptyView()
        case 1: EquatableSlot(changing: changing[0], returns: returns, erases: true)
        default: Text("many")
        }
    }
}

struct IndexedSlots: View {
    let changing: [Int]
    let returns: Returns

    var body: some View {
        ForEach(changing.indices, id: \.self) { index in
            EquatableSlot(changing: changing[index], returns: returns, erases: true)
        }
    }
}

final class CaptureBox {
    let returns: Returns
    let site: Int

    init(returns: Returns, site: Int) {
        self.returns = returns
        self.site = site
    }
}

struct NumberCollection: RandomAccessCollection {
    let count: Int
    let tag: Int
    let storage: [Int]

    init(count: Int, tag: Int, stores: Bool) {
        self.count = count
        self.tag = tag
        storage = stores ? [tag] : []
    }

    var startIndex: Int { 0 }
    var endIndex: Int { count }

    subscript(position: Int) -> Int { position }
}

nonisolated(unsafe) var cacheReturns: Returns?

@Observable
final class DeferredSignal {
    var serial = 0
    @ObservationIgnored var pending: [() -> Void] = []

    func postpone(_ action: @escaping () -> Void) {
        pending.append(action)
        serial += 1
    }

    func flush() {
        let actions = pending
        pending = []
        actions.forEach { $0() }
    }
}

struct SelfFeedingRows: View {
    @State private var count = 0
    @State private var flips = false
    @State private var signal = DeferredSignal()
    @State private var appears = 0

    func run(_ action: @escaping () -> Void) {
        if option("deferred") {
            signal.postpone(action)
        } else {
            action()
        }
    }

    var body: some View {
        VStack {
            Text("count \(count)")
            if flips {
                Text("a").onAppear {
                    appears += 1
                    if appears < 40 { log("a appears") }
                    run { flips = false }
                }
            } else {
                Text("b").onAppear {
                    appears += 1
                    if appears < 40 { log("b appears") }
                    run { flips = true }
                }
            }
        }
        .overlay {
            Color.clear
                .frame(width: 1, height: 1)
                .onAppear { signal.flush() }
                .id(signal.serial)
        }
        .onChange(of: count) { count += 1 }
        .onAppear { run { count += 1 } }
    }
}

struct Root: View {
    var body: some View {
        let _ = log("root shows \(mode)")
        Group {
            switch mode {
            case "appear": StateRows()
            case "observable": ObservableRows()
            case "task": TaskRows()
            case "scroll": ScrollRows()
            case "changewrites": ChangeWritesRows()
            case "geometry": GeometryRows()
            case "click": ClickRows()
            case "anim": AnimatedRows()
            case "chain": ChainRows()
            case "cache": CacheRows()
            case "selffeed": SelfFeedingRows()
            default: Text("unknown mode \(mode)")
            }
        }
        .frame(width: 400, height: 520, alignment: .top)
    }
}

#if os(macOS)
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
final class Driver {
    var hosting: NSHostingView<Root>!
    var window: NSWindow!

    func show() {
        hosting = NSHostingView(rootView: Root())
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.animationBehavior = .none
        window.orderFrontRegardless()
        settle(600)
    }

    func step(_ name: String, _ action: () -> Void) {
        print("== \(name)")
        Turns.logged = false
        action()
        settle(400)
        print("t\(Turns.turn) == end of \(name)")
    }

    func scroll(by delta: CGFloat) {
        guard let scroll = scrollViews(in: hosting).first else {
            print("no scroll view")
            return
        }
        let origin = scroll.contentView.bounds.origin
        scroll.contentView.scroll(to: NSPoint(x: origin.x, y: origin.y + delta))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    func click(_ frame: CGRect) {
        let point = NSPoint(x: frame.midX, y: hosting.bounds.height - frame.midY)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) else { continue }
            window.sendEvent(event)
        }
    }

    func runCache() {
        Turns.quiet = true
        let steps = number("steps", 25)
        let by = CGFloat(number("by", 600))
        print("step realized live sizings placements bodies appears turns summary")
        for index in 1...steps {
            RowCounts.made = 0
            RowCounts.sizings = 0
            RowCounts.placements = 0
            RowCounts.bodies = 0
            RowCounts.appears = 0
            let turn = Turns.turn
            scroll(by: by)
            settle(150)
            print("\(index) \(RowCounts.made) \(RowCounts.live) \(RowCounts.sizings) \(RowCounts.placements) \(RowCounts.bodies) \(RowCounts.appears) \(Turns.turn - turn) \(cacheReturns?.summary ?? "-")")
        }
    }

    func run() {
        let showsFirst = option("first") || mode == "scroll" || mode == "cache"
        gate.show = showsFirst
        print("== first frame\(showsFirst ? " with rows" : "")")
        show()
        print("t\(Turns.turn) == end of first frame")
        switch mode {
        case "scroll":
            step("scroll one screen") { scroll(by: 300) }
            step("scroll one more screen") { scroll(by: 300) }
        case "click":
            step("click Show") { click(gate.buttonFrame) }
        case "cache":
            runCache()
        default:
            if !showsFirst {
                step("gate opens") { gate.show = true }
            }
        }
        print("done")
    }
}

@MainActor
func runOnMac() {
    setvbuf(stdout, nil, _IOLBF, 0)
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    observeTurns()
    print("mode \(arguments.joined(separator: " "))")
    Driver().run()
}

@main
enum ProbeMain {
    static func main() {
        MainActor.assumeIsolated { runOnMac() }
    }
}

#else

@MainActor
var driverStarted = false

@MainActor
func runOnIOS() async {
    let showsFirst = option("first")
    print("t\(Turns.turn) == end of first frame")
    try? await Task.sleep(for: .milliseconds(800))
    if !showsFirst {
        print("== gate opens")
        Turns.logged = false
        gate.show = true
        try? await Task.sleep(for: .milliseconds(600))
        print("t\(Turns.turn) == end of gate opens")
    }
    print("done")
}

@main
struct ProbeApp: App {
    init() {
        setvbuf(stdout, nil, _IOLBF, 0)
        gate.show = option("first")
        observeTurns()
        print("mode \(arguments.joined(separator: " "))")
        print("== first frame\(option("first") ? " with rows" : "")")
    }

    var body: some Scene {
        WindowGroup {
            Root()
                .onAppear {
                    guard !driverStarted else { return }
                    driverStarted = true
                    Task { await runOnIOS() }
                }
        }
    }
}
#endif
