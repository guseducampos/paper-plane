import Combine
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

enum Layout: String {
    case plain, section, form, decorated, badges, swipe, selection, implicit, links, delete, statics, menu, buttons, controls, disclosure, lazy
}

enum Wrap: String {
    case plain, adaptor, norec, late, hoist, bare, anyrow, slotonly, anyslot, anylate, anyhoist, unary, unarylate, unaryhoist, boxed, boxedlate, boxedhoist, boxnoif, zstack, zstacknoif, anyonly, boxconcrete, boxany, boxifconcrete, hstack, recorder, selfhoist, selfhoistlate, padded, outer, outerhstack
}

struct Event {
    enum Kind { case body, leaseMade, leaseReleased, appear, slotBody }
    let kind: Kind
    let raw: Int
    let serial: Int
}

enum Log {
    nonisolated(unsafe) static var events: [Event] = []
    nonisolated(unsafe) static var serial = 0
    nonisolated(unsafe) static var lastSerial: [Int: Int] = [:]
    nonisolated(unsafe) static var liveLeases: [Int: Int] = [:]

    static func note(_ kind: Event.Kind, _ raw: Int, serial: Int = 0) {
        events.append(Event(kind: kind, raw: raw, serial: serial))
        switch kind {
        case .leaseMade: liveLeases[raw, default: 0] += 1
        case .leaseReleased: liveLeases[raw, default: 0] -= 1
        default: break
        }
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

struct Item: Identifiable, Hashable {
    let raw: Int
    var id: Int { raw }
}

@Observable
final class Model {
    var items: [Item]
    var counter = 0
    var scrollRequest = 0
    var scrollTarget = 0
    var selection: Int?
    var shown = false
    var editing = false

    init(count: Int) {
        items = (0..<count).map { Item(raw: $0) }
    }
}

let arguments = CommandLine.arguments
func option(_ name: String, _ fallback: Int) -> Int {
    Int(arguments.first(where: { $0.hasPrefix(name + "=") })?.dropFirst(name.count + 1) ?? "") ?? fallback
}
let layout = Layout(rawValue: arguments.count > 1 ? arguments[1] : "plain") ?? .plain
let wrap = Wrap(rawValue: arguments.count > 2 ? arguments[2] : "plain") ?? .plain
let rowCount = arguments.count > 3 ? Int(arguments[3]) ?? 1000 : 1000
let measuresCost = arguments.contains("cost")
let scrollsLong = arguments.contains("long")
let capturesCounter = arguments.contains("capture")
let captureKind = arguments.first(where: { $0.hasPrefix("capture=") }).map { String($0.dropFirst(8)) } ?? ""
let fixedHeight = arguments.contains("fixed")
let reportsVisible = arguments.contains("visible")
let ownerCaptureKinds: Set<String> = ["state", "statesame", "binding", "bindingsame", "bindingarray", "bindingarraysame"]
let rowModifierName = arguments.first(where: { $0.hasPrefix("mod=") }).map { String($0.dropFirst(4)) } ?? ""
let sharedTick = MainActor.assumeIsolated { Tick() }

@MainActor @Observable
final class Tick {
    var value = 0
}

enum Fired {
    nonisolated(unsafe) static var changes: [Int] = []
}

let longSteps = option("steps", 60)
let longStride = CGFloat(option("by", 500))
let shotDirectory: String = {
    #if os(macOS)
    arguments.first(where: { $0.hasPrefix("out=") }).map { String($0.dropFirst(4)) } ?? FileManager.default.currentDirectoryPath
    #else
    NSTemporaryDirectory()
    #endif
}()

struct RowBody: View {
    let raw: Int
    var captured = 0
    @State private var box = StateBox()
    @StateObject private var lease: Lease

    init(raw: Int, owned: Bool, captured: Int = 0) {
        self.raw = raw
        self.captured = captured
        _lease = StateObject(wrappedValue: Lease(raw: owned ? raw : -1 - raw))
    }

    var body: some View {
        Log.note(.body, raw, serial: box.serial)
        return Text("Row \(raw)")
            .frame(height: fixedHeight ? 30 : nil)
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            .onAppear { Log.note(.appear, raw) }
    }
}

struct DecoratedRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned)
            .listRowBackground(raw % 2 == 0 ? Color.yellow : Color.mint)
            .listRowInsets(EdgeInsets(top: 0, leading: raw % 3 == 0 ? 60 : 24, bottom: 0, trailing: 8))
            .listRowSeparator(raw % 4 == 1 ? .hidden : .visible)
            .listRowSeparatorTint(raw % 4 == 2 ? Color.red : Color.blue)
    }
}

struct BadgeRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).badge(raw % 5 == 0 ? raw : 0)
    }
}

struct SwipeRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).swipeActions(edge: .trailing) {
            Button("Flag \(raw)") {}.tint(.orange)
        }
    }
}

struct TaggedRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).tag(raw + 100_000)
    }
}

struct MenuRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).contextMenu { Button("Copy \(raw)") {} }
    }
}

struct LinkRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        NavigationLink(value: raw) { RowBody(raw: raw, owned: owned) }
    }
}

struct ButtonRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        Button { Fired.changes.append(raw) } label: { RowBody(raw: raw, owned: owned) }
    }
}

struct ControlRow: View {
    let raw: Int
    let owned: Bool
    @State private var on = false
    @State private var choice = 0

    var body: some View {
        switch raw % 3 {
        case 0: Toggle("Toggle \(raw)", isOn: $on)
        case 1: Picker("Picker \(raw)", selection: $choice) { Text("One").tag(0); Text("Two").tag(1) }
        default: LabeledContent("Label \(raw)", value: "Value")
        }
    }
}

struct DisclosureRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        DisclosureGroup("Group \(raw)", isExpanded: .constant(raw % 2 == 0)) {
            Text("Child A of \(raw)")
            Text("Child B of \(raw)")
        }
    }
}

struct DeleteGateRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        if rowModifierName == "movedisabled" {
            RowBody(raw: raw, owned: owned).moveDisabled(raw % 2 == 0)
        } else {
            RowBody(raw: raw, owned: owned).deleteDisabled(raw % 2 == 0)
        }
    }
}

struct ChangeRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).onChange(of: sharedTick.value) { Fired.changes.append(raw) }
    }
}

struct TaskRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).task { Fired.changes.append(raw) }
    }
}

struct TaskIDRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).task(id: sharedTick.value) { Fired.changes.append(raw) }
    }
}

struct ReceiveRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).onReceive(tickPublisher) { _ in Fired.changes.append(raw) }
    }
}

struct AppearRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).onAppear { Fired.changes.append(raw) }
    }
}

struct DisappearRow: View {
    let raw: Int
    let owned: Bool

    var body: some View {
        RowBody(raw: raw, owned: owned).onDisappear { Fired.changes.append(raw) }
    }
}

let tickPublisher = PassthroughSubject<Int, Never>()

@MainActor
func anyRow(_ raw: Int, owned: Bool, traits: Bool, captured: Int) -> AnyView {
    guard traits else { return AnyView(RowBody(raw: raw, owned: owned, captured: captured)) }
    switch layout {
    case .decorated: return AnyView(DecoratedRow(raw: raw, owned: owned))
    case .swipe: return AnyView(SwipeRow(raw: raw, owned: owned))
    case .badges: return AnyView(BadgeRow(raw: raw, owned: owned))
    case .selection: return AnyView(TaggedRow(raw: raw, owned: owned))
    case .menu: return AnyView(MenuRow(raw: raw, owned: owned))
    case .links: return AnyView(LinkRow(raw: raw, owned: owned))
    case .buttons: return AnyView(ButtonRow(raw: raw, owned: owned))
    case .controls: return AnyView(ControlRow(raw: raw, owned: owned))
    case .disclosure: return AnyView(DisclosureRow(raw: raw, owned: owned))
    default:
        if rowModifierName == "onchange" { return AnyView(ChangeRow(raw: raw, owned: owned)) }
        if rowModifierName.hasSuffix("disabled") { return AnyView(DeleteGateRow(raw: raw, owned: owned)) }
        return AnyView(RowBody(raw: raw, owned: owned, captured: captured))
    }
}

extension View {
    @ViewBuilder
    func hoistedTraits(_ raw: Int) -> some View {
        switch layout {
        case .decorated:
            self
            .listRowBackground(raw % 2 == 0 ? Color.yellow : Color.mint)
                .listRowInsets(EdgeInsets(top: 0, leading: raw % 3 == 0 ? 60 : 24, bottom: 0, trailing: 8))
                .listRowSeparator(raw % 4 == 1 ? .hidden : .visible)
                .listRowSeparatorTint(raw % 4 == 2 ? Color.red : Color.blue)
        case .swipe:
            self.swipeActions(edge: .trailing) {
                Button("Flag \(raw)") {}.tint(.orange)
            }
        case .selection:
            self.tag(raw + 100_000)
        case .menu:
            self.contextMenu { Button("Copy \(raw)") {} }
        default:
            self
        }
    }
}

final class RowSizes {
    var last: CGSize?
}

struct SizeRecorder: SwiftUI.Layout {
    let sizes: RowSizes

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let row = subviews.first else { return .zero }
        let size = row.sizeThatFits(proposal)
        sizes.last = size
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        sizes.last = bounds.size
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

@MainActor @Observable
final class Deliveries {
    var version = 0
    @ObservationIgnored var delivered: Set<Int> = []
    @ObservationIgnored var scheduled = false

    func request(_ raw: Int) {
        guard !delivered.contains(raw) else { return }
        delivered.insert(raw)
        guard !scheduled else { return }
        scheduled = true
        DispatchQueue.main.async {
            self.scheduled = false
            self.version += 1
        }
    }
}

let deliveries = MainActor.assumeIsolated { Deliveries() }
let sizes = RowSizes()

struct Slot: View {
    let raw: Int
    let captured: Int
    @StateObject private var lease: Lease
    @State private var shownOnce = false

    init(raw: Int, captured: Int) {
        self.raw = raw
        self.captured = captured
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }

    var body: some View {
        let _ = Log.note(.slotBody, raw)
        let ready = (wrap != .late && wrap != .anylate) || isDelivered
        if ready {
            if wrap == .adaptor || wrap == .late {
                SizeRecorder(sizes: sizes) {
                    anyRow(raw, owned: false, traits: true, captured: captured)
                }
            } else {
                anyRow(raw, owned: false, traits: wrap != .hoist && wrap != .anyhoist, captured: captured)
            }
        } else {
            let size = sizes.last ?? CGSize(width: 1000, height: 1000)
            Color.clear.frame(width: size.width, height: size.height)
        }
    }

    private var isDelivered: Bool {
        _ = deliveries.version
        if deliveries.delivered.contains(raw), deliveries.version > 0 { return true }
        deliveries.request(raw)
        return false
    }
}

struct UnarySlot: View {
    let raw: Int
    let captured: Int
    @StateObject private var lease: Lease

    init(raw: Int, captured: Int) {
        self.raw = raw
        self.captured = captured
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }

    var body: AnyView {
        Log.note(.slotBody, raw)
        guard wrap != .unarylate || isDelivered else {
            let size = sizes.last ?? CGSize(width: 1000, height: 1000)
            return AnyView(Color.clear.frame(width: size.width, height: size.height))
        }
        return anyRow(raw, owned: false, traits: wrap != .unaryhoist, captured: captured)
    }

    private var isDelivered: Bool {
        _ = deliveries.version
        if deliveries.delivered.contains(raw), deliveries.version > 0 { return true }
        deliveries.request(raw)
        return false
    }
}

struct BoxedSlot: View {
    let raw: Int
    let captured: Int
    @StateObject private var lease: Lease

    init(raw: Int, captured: Int) {
        self.raw = raw
        self.captured = captured
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }

    var body: some View {
        let _ = Log.note(.slotBody, raw)
        SizeRecorder(sizes: sizes) {
            if wrap != .boxedlate || isDelivered {
                anyRow(raw, owned: false, traits: wrap != .boxedhoist, captured: captured)
            } else {
                let size = sizes.last ?? CGSize(width: 1000, height: 1000)
                Color.clear.frame(width: size.width, height: size.height)
            }
        }
    }

    private var isDelivered: Bool {
        _ = deliveries.version
        if deliveries.delivered.contains(raw), deliveries.version > 0 { return true }
        deliveries.request(raw)
        return false
    }
}

struct ShapeSlot: View {
    let raw: Int
    let captured: Int
    @StateObject private var lease: Lease

    init(raw: Int, captured: Int) {
        self.raw = raw
        self.captured = captured
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }

    var body: some View {
        let _ = Log.note(.slotBody, raw)
        switch wrap {
        case .boxnoif:
            SizeRecorder(sizes: sizes) { anyRow(raw, owned: false, traits: true, captured: captured) }
        case .zstack:
            ZStack {
                if raw > -100 {
                    anyRow(raw, owned: false, traits: true, captured: captured)
                } else {
                    Color.clear
                }
            }
        case .zstacknoif:
            ZStack { anyRow(raw, owned: false, traits: true, captured: captured) }
        default:
            anyRow(raw, owned: false, traits: true, captured: captured)
        }
    }
}

struct Outer: View {
    let raw: Int
    var body: some View { RowBody(raw: raw, owned: true).padding(2) }
}

struct OuterHStack: View {
    let raw: Int
    @State private var own = StateBox()
    var body: some View {
        HStack { RowBody(raw: raw, owned: true) }.onAppear { Log.note(.slotBody, own.serial) }
    }
}

struct SelfHoistSlot: View {
    let raw: Int
    @StateObject private var lease: Lease
    init(raw: Int) {
        self.raw = raw
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }
    var body: some View {
        let _ = Log.note(.slotBody, raw)
        let ready = wrap != .selfhoistlate || isDelivered
        let decorated = ready && layout == .decorated
        SizeRecorder(sizes: sizes) {
            if ready {
                anyRow(raw, owned: false, traits: false, captured: 0)
            } else {
                Color.clear.frame(width: sizes.last?.width ?? 1000, height: sizes.last?.height ?? 1000)
            }
        }
        .listRowBackground(decorated ? (raw % 2 == 0 ? Color.yellow : Color.mint) : nil)
        .listRowInsets(decorated ? EdgeInsets(top: 0, leading: raw % 3 == 0 ? 60 : 24, bottom: 0, trailing: 8) : nil)
        .listRowSeparator(decorated ? (raw % 4 == 1 ? .hidden : .visible) : .automatic)
        .listRowSeparatorTint(decorated ? (raw % 4 == 2 ? Color.red : Color.blue) : nil)
    }
    private var isDelivered: Bool {
        _ = deliveries.version
        if deliveries.delivered.contains(raw), deliveries.version > 0 { return true }
        deliveries.request(raw)
        return false
    }
}

struct BoxConcrete: View {
    let raw: Int
    @StateObject private var lease: Lease
    init(raw: Int) {
        self.raw = raw
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }
    var body: some View {
        let _ = Log.note(.slotBody, raw)
        SizeRecorder(sizes: sizes) { RowBody(raw: raw, owned: false) }
    }
}

struct BoxAny: View {
    let raw: Int
    @StateObject private var lease: Lease
    init(raw: Int) {
        self.raw = raw
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }
    var body: some View {
        let _ = Log.note(.slotBody, raw)
        SizeRecorder(sizes: sizes) { AnyView(RowBody(raw: raw, owned: false)) }
    }
}

struct BoxIfConcrete: View {
    let raw: Int
    @StateObject private var lease: Lease
    init(raw: Int) {
        self.raw = raw
        _lease = StateObject(wrappedValue: Lease(raw: raw))
    }
    var body: some View {
        let _ = Log.note(.slotBody, raw)
        SizeRecorder(sizes: sizes) {
            if raw > -100 {
                RowBody(raw: raw, owned: false)
            } else {
                Color.clear
            }
        }
    }
}

struct Payload {
    var number: Int
    var label: String
}

struct InnerHolder {
    var values: [Int]
}

struct NestedHolder {
    var inner: InnerHolder
}

enum Choice {
    case first(Int)
    case second
}

enum Plain {
    case a, b
}

struct AlwaysEqualPOD: Equatable {
    var value: Int
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

struct AlwaysEqualText: Equatable {
    var value: Int
    var label: String
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

struct NeverEqualPOD: Equatable {
    var value: Int
    static func == (lhs: Self, rhs: Self) -> Bool { false }
}

struct NeverEqualText: Equatable {
    var value: Int
    var label: String
    static func == (lhs: Self, rhs: Self) -> Bool { false }
}

final class Handle {}

struct EquatableMixed: Equatable {
    var number: Double
    var label: String
}

struct PlainMixed {
    var number: Double
    var label: String
}

struct Mixed2: Equatable {
    var number: Double
    var label: String
}

struct Payload2 {
    var inner: AlwaysEqualText
}

struct Opaque {
    var number: Int
}

func zero(_ choice: Choice) -> Int {
    switch choice {
    case .first: 0
    case .second: 0
    }
}

struct OwnerRows: View {
    let model: Model
    @State private var value = 0

    var body: some View {
        let _ = model.counter
        container {
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: value * 0) }
        }
        .onChange(of: model.counter) { if captureKind == "state" { value = model.counter } }
    }
}

struct BindingRowsHost: View {
    let model: Model
    @State private var value = 0

    var body: some View {
        BindingRows(model: model, value: $value)
            .onChange(of: model.counter) { if captureKind == "binding" || captureKind == "bindingarray" { value = model.counter } }
    }
}

struct BindingRows: View {
    let model: Model
    @Binding var value: Int

    var body: some View {
        if captureKind.hasPrefix("bindingarray") {
            let bindings = [$value]
            container {
                ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: bindings.count - 1) }
            }
        } else {
            container {
                ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: value * 0) }
            }
        }
    }
}

@ViewBuilder
func container<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    if layout == .lazy {
        ScrollView { LazyVStack(spacing: 0) { content() } }
    } else {
        List { content() }
    }
}

struct Rows: View {
    let model: Model
    var tick = 0
    var other = 0

    var body: some View {
        let captured = capturesCounter ? model.counter : 0
        let _ = model.counter
        if wrap == .plain {
            plainRows(captured)
        } else {
            wrappedRows(captured)
        }
    }

    @ViewBuilder
    private func plainRows(_ captured: Int) -> some View {
        switch layout {
        case .decorated: ForEach(model.items) { DecoratedRow(raw: $0.raw, owned: true) }
        case .swipe: ForEach(model.items) { SwipeRow(raw: $0.raw, owned: true) }
        case .badges: ForEach(model.items) { BadgeRow(raw: $0.raw, owned: true) }
        case .selection: ForEach(model.items) { TaggedRow(raw: $0.raw, owned: true) }
        case .menu: ForEach(model.items) { MenuRow(raw: $0.raw, owned: true) }
        case .links: ForEach(model.items) { LinkRow(raw: $0.raw, owned: true) }
        case .buttons: ForEach(model.items) { ButtonRow(raw: $0.raw, owned: true) }
        case .controls: ForEach(model.items) { ControlRow(raw: $0.raw, owned: true) }
        case .disclosure: ForEach(model.items) { DisclosureRow(raw: $0.raw, owned: true) }
        case .delete:
            if rowModifierName.hasSuffix("disabled") {
                ForEach(model.items) { DeleteGateRow(raw: $0.raw, owned: true) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
                    .onMove { source, destination in model.items.move(fromOffsets: source, toOffset: destination) }
            } else {
                ForEach(model.items) { RowBody(raw: $0.raw, owned: true) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
            }
        default:
            if rowModifierName == "task" {
                ForEach(model.items) { TaskRow(raw: $0.raw, owned: true) }
            } else if rowModifierName == "taskid" {
                ForEach(model.items) { TaskIDRow(raw: $0.raw, owned: true) }
            } else if rowModifierName == "onreceive" {
                ForEach(model.items) { ReceiveRow(raw: $0.raw, owned: true) }
            } else if rowModifierName == "onappear" {
                ForEach(model.items) { AppearRow(raw: $0.raw, owned: true) }
            } else if rowModifierName == "ondisappear" {
                ForEach(model.items) { DisappearRow(raw: $0.raw, owned: true) }
            } else if rowModifierName == "onchange" {
                ForEach(model.items) { ChangeRow(raw: $0.raw, owned: true) }
            } else if !captureKind.isEmpty {
                capturingRows()
            } else {
                ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: captured) }
            }
        }
    }

    @ViewBuilder
    private func capturingRows() -> some View {
        switch captureKind {
        case "int":
            let changing = model.counter
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: changing * 0) }
        case "same":
            let constant = 7
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: constant - 7) }
        case "string":
            let label = String(repeating: "x", count: 40)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: label.count - 40) }
        case "array":
            let list = Array(repeating: 1, count: 8)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: list.count - 8) }
        case "self", "selfsame", "selfother":
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: tick * 0) }
        case "double":
            let v = Double(model.counter)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: Int(v) * 0) }
        case "doublesame":
            let v = 2.5
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: Int(v) * 0) }
        case "nan":
            let v = Double.nan
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.isNaN ? 0 : 0) }
        case "negzero":
            let v = model.counter % 2 == 0 ? 0.0 : -0.0
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == 0 ? 0 : 1) }
        case "bool":
            let v = model.counter % 2 == 0
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v ? 0 : 0) }
        case "optional":
            let v: Int? = model.counter
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: (v ?? 0) * 0) }
        case "optionalsame":
            let v: Int? = model.counter >= 0 ? 3 : nil
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: (v ?? 0) * 0) }
        case "enum":
            let v = Choice.first(model.counter)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: zero(v)) }
        case "enumsame":
            let v = Choice.first(4)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: zero(v)) }
        case "plainenum":
            let v: Plain = model.counter % 2 == 0 ? .a : .b
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == .a ? 0 : 0) }
        case "struct":
            let v = Payload(number: model.counter, label: "x")
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.number * 0) }
        case "structsame":
            let v = Payload(number: 1, label: String(repeating: "x", count: 40))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.number - 1) }
        case "structlabel":
            let v = Payload(number: 1, label: String(repeating: "x", count: 40 + model.counter % 2))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.number - 1) }
        case "date":
            let v = Date(timeIntervalSince1970: Double(model.counter))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: Int(v.timeIntervalSince1970) * 0) }
        case "datesame":
            let v = Date(timeIntervalSince1970: 1_700_000_000)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: Int(v.timeIntervalSince1970) * 0) }
        case "closure":
            let base = 7
            let f: () -> Int = { base }
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: f() - 7) }
        case "closurechange":
            let base = model.counter
            let f: () -> Int = { base }
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: f() * 0) }
        case "closureswap":
            let f: () -> Int = model.counter % 2 == 0 ? { 7 } : { 8 }
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: f() * 0) }
        case "setorder":
            let v: Set<String> = model.counter % 2 == 0 ? ["alpha", "beta", "gamma"] : ["gamma", "beta", "alpha"]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 3) }
        case "dictionarysame":
            let v = ["alpha": model.counter >= 0 ? 1 : 2, "beta": 2]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 2) }
        case "dictionarychange":
            let v = ["alpha": model.counter, "beta": 2]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 2) }
        case "color":
            let v: Color = model.counter % 2 == 0 ? .red : .blue
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == .green ? 1 : 0) }
        case "colorsame":
            let v: Color = model.counter >= 0 ? .red : .blue
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == .green ? 1 : 0) }
        case "closurethin":
            let f: () -> Int = { 7 }
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: f() - 7) }
        case "nested":
            let v = NestedHolder(inner: InnerHolder(values: Array(repeating: 1, count: 8)))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.inner.values.count - 8) }
        case "nestedchange":
            let v = NestedHolder(inner: InnerHolder(values: [model.counter]))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.inner.values.count - 1) }
        case "arraychange":
            let v = [model.counter]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "stringchange":
            let v = "\(model.counter)"
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.isEmpty ? 1 : 0) }
        case "object":
            let v = model
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: ObjectIdentifier(v) == ObjectIdentifier(v) ? 0 : 1) }
        case "objectnew":
            let v = Handle()
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: ObjectIdentifier(v) == ObjectIdentifier(v) ? 0 : 1) }
        case "alwayseqpod":
            let v = AlwaysEqualPOD(value: model.counter)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.value * 0) }
        case "alwayseqtext":
            let v = AlwaysEqualText(value: model.counter, label: "x")
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.value * 0) }
        case "nevereqpod":
            let v = NeverEqualPOD(value: 1)
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.value - 1) }
        case "nevereqtext":
            let v = NeverEqualText(value: 1, label: String(repeating: "x", count: 40))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.value - 1) }
        case "eqstructnan":
            let v = EquatableMixed(number: .nan, label: String(repeating: "x", count: 40))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.label.count - 40) }
        case "structnan":
            let v = PlainMixed(number: .nan, label: String(repeating: "x", count: 40))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.label.count - 40) }
        case "arraynoneq":
            let v = [Opaque(number: 1), Opaque(number: 2)]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 2) }
        case "arraynoneqchange":
            let v = [Opaque(number: model.counter), Opaque(number: 2)]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 2) }
        case "optionalnan":
            let v: Double? = .nan
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == nil ? 1 : 0) }
        case "optionaleqnan":
            let v: Mixed2? = Mixed2(number: .nan, label: String(repeating: "x", count: 40))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v == nil ? 1 : 0) }
        case "arrayeqnan":
            let v = [Mixed2(number: .nan, label: "x")]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "arraystring":
            let v = [String(repeating: "x", count: 40)]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "arraystringsmall":
            let v = [String(repeating: "x", count: 3)]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "arraypayload":
            let v = [Payload(number: 1, label: String(repeating: "x", count: 40))]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "arrayobject":
            let v = [Handle()]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "fieldeqtext":
            let v = Payload2(inner: AlwaysEqualText(value: model.counter, label: "x"))
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.inner.value * 0) }
        case "arraynan":
            let v = [Double.nan]
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.count - 1) }
        case "arraysamestorage":
            let v = model.items
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v.isEmpty ? 1 : 0) }
        case "once":
            let v = model.counter >= 10 ? 1 : 0
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true, captured: v * 0) }
        default:
            ForEach(model.items) { RowBody(raw: $0.raw, owned: true) }
        }
    }

    @ViewBuilder
    private func wrappedRows(_ captured: Int) -> some View {
        let raws = model.items.map(\.raw)
        switch wrap {
        case .bare:
            ForEach(raws, id: \.self) { _UnaryViewAdaptor(RowBody(raw: $0, owned: true, captured: captured)) }
        case .anyrow:
            ForEach(raws, id: \.self) { anyRow($0, owned: true, traits: true, captured: captured) }
        case .slotonly:
            ForEach(raws, id: \.self) { Slot(raw: $0, captured: captured) }
        case .anyslot, .anylate:
            if layout == .delete {
                ForEach(raws, id: \.self) { AnyView(Slot(raw: $0, captured: captured)) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
            } else {
                ForEach(raws, id: \.self) { AnyView(Slot(raw: $0, captured: captured)) }
            }
        case .unary, .unarylate:
            if layout == .delete {
                ForEach(raws, id: \.self) { UnarySlot(raw: $0, captured: captured) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
            } else {
                ForEach(raws, id: \.self) { UnarySlot(raw: $0, captured: captured) }
            }
        case .unaryhoist:
            ForEach(raws, id: \.self) { UnarySlot(raw: $0, captured: captured).hoistedTraits($0) }
        case .boxed, .boxedlate:
            if layout == .delete, rowModifierName.hasSuffix("disabled") {
                ForEach(raws, id: \.self) { BoxedSlot(raw: $0, captured: captured) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
                    .onMove { source, destination in model.items.move(fromOffsets: source, toOffset: destination) }
            } else if layout == .delete {
                ForEach(raws, id: \.self) { BoxedSlot(raw: $0, captured: captured) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
            } else {
                ForEach(raws, id: \.self) { BoxedSlot(raw: $0, captured: captured) }
            }
        case .boxnoif, .zstack, .zstacknoif, .anyonly:
            ForEach(raws, id: \.self) { ShapeSlot(raw: $0, captured: captured) }
        case .padded:
            ForEach(raws, id: \.self) { raw in RowBody(raw: raw, owned: true).padding(2) }
        case .outer:
            ForEach(raws, id: \.self) { raw in Outer(raw: raw) }
        case .outerhstack:
            ForEach(raws, id: \.self) { raw in OuterHStack(raw: raw) }
        case .hstack:
            ForEach(raws, id: \.self) { raw in HStack { RowBody(raw: raw, owned: true) } }
        case .recorder:
            ForEach(raws, id: \.self) { raw in SizeRecorder(sizes: sizes) { RowBody(raw: raw, owned: true) } }
        case .selfhoist, .selfhoistlate:
            ForEach(raws, id: \.self) { SelfHoistSlot(raw: $0) }
        case .boxconcrete:
            ForEach(raws, id: \.self) { BoxConcrete(raw: $0) }
        case .boxany:
            ForEach(raws, id: \.self) { BoxAny(raw: $0) }
        case .boxifconcrete:
            ForEach(raws, id: \.self) { BoxIfConcrete(raw: $0) }
        case .boxedhoist:
            ForEach(raws, id: \.self) { BoxedSlot(raw: $0, captured: captured).hoistedTraits($0) }
        case .anyhoist:
            ForEach(raws, id: \.self) { AnyView(Slot(raw: $0, captured: captured).hoistedTraits($0)) }
        case .hoist:
            ForEach(raws, id: \.self) { _UnaryViewAdaptor(Slot(raw: $0, captured: captured)).hoistedTraits($0) }
        default:
            if layout == .delete {
                ForEach(raws, id: \.self) { _UnaryViewAdaptor(Slot(raw: $0, captured: captured)) }
                    .onDelete { offsets in model.items.remove(atOffsets: offsets) }
            } else {
                ForEach(raws, id: \.self) { _UnaryViewAdaptor(Slot(raw: $0, captured: captured)) }
            }
        }
    }
}

struct ListBody: View {
    let model: Model

    var body: some View {
        switch layout {
        case .section:
            List {
                Section {
                    Rows(model: model)
                } header: {
                    Text("Header")
                } footer: {
                    Text("Footer")
                }
            }
        case .form, .controls:
            Form {
                Section("Rows") { Rows(model: model) }
            }
        case .selection, .implicit:
            List(selection: Binding(get: { model.selection }, set: { model.selection = $0 })) { Rows(model: model) }
        case .links:
            NavigationStack {
                List { Rows(model: model) }
                    .navigationDestination(for: Int.self) { Text("Detail \($0)") }
            }
        case .statics:
            List {
                Text("Before")
                Rows(model: model)
                Text("After")
            }
        case .delete:
            List { Rows(model: model) }
            #if os(iOS)
                .environment(\.editMode, .constant(model.editing ? .active : .inactive))
            #endif
        default:
            if ownerCaptureKinds.contains(captureKind) {
                if captureKind.hasPrefix("binding") {
                    BindingRowsHost(model: model)
                } else {
                    OwnerRows(model: model)
                }
            } else {
                container {
                    Rows(model: model, tick: captureKind == "self" ? model.counter : 0, other: captureKind == "selfother" ? model.counter : 0)
                }
            }
        }
    }
}

struct Root: View {
    let model: Model

    var body: some View {
        Group {
            if model.shown {
                ScrollViewReader { proxy in
                    ListBody(model: model)
                        .onChange(of: model.scrollRequest) {
                            proxy.scrollTo(model.scrollTarget, anchor: .top)
                        }
                }
            } else {
                Color.white
            }
        }
        #if os(macOS)
        .frame(width: 400, height: 520)
        #endif
        .environment(\.colorScheme, .light)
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
    return joined.count > 100 ? String(joined.prefix(100)) + "..." : joined
}

func threadTime() -> Double {
    var spec = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &spec)
    return Double(spec.tv_sec) * 1000 + Double(spec.tv_nsec) / 1_000_000
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
}

func settle(_ milliseconds: Int) async {
    try? await Task.sleep(for: .milliseconds(milliseconds))
}

#if os(macOS)
func allViews(_ view: NSView) -> [NSView] {
    [view] + view.subviews.flatMap(allViews)
}
#else
func allViews(_ view: UIView) -> [UIView] {
    [view] + view.subviews.flatMap(allViews)
}
#endif

@MainActor
final class Driver {
    let model: Model
    #if os(macOS)
    var hosting: NSHostingView<Root>!
    var window: NSWindow!
    #endif

    init(model: Model) {
        self.model = model
    }

    #if os(macOS)
    var root: NSView { hosting }
    func open() {
        hosting = NSHostingView(rootView: Root(model: model))
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 400, height: 520), styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.animationBehavior = .none
        window.orderFrontRegardless()
    }
    var scrollView: NSScrollView? {
        allViews(root).compactMap { $0 as? NSScrollView }.max { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }
    }
    var offset: CGFloat { scrollView?.contentView.bounds.origin.y ?? 0 }
    func scroll(to y: CGFloat) async {
        guard let scroll = scrollView else { return }
        scroll.contentView.scroll(to: NSPoint(x: 0, y: y))
        scroll.reflectScrolledClipView(scroll.contentView)
        await settle(scrollsLong ? 40 : 150)
    }
    func geometry() -> String {
        guard let table = allViews(root).compactMap({ $0 as? NSTableView }).first else { return "no table view" }
        let visible = table.rows(in: table.visibleRect)
        let rects = (visible.location..<min(visible.location + 8, table.numberOfRows)).map { row -> String in
            let rect = table.rect(ofRow: row)
            return String(format: "%d:%.1f+%.1f", row, rect.minY, rect.height)
        }
        let actions = (visible.location..<min(visible.location + 6, table.numberOfRows)).map { row in
            table.delegate?.tableView?(table, rowActionsForRow: row, edge: .trailing).count ?? -1
        }
        let content = table.frame.height
        return "table rows \(table.numberOfRows) content \(Int(content)) offset \(Int(offset)) visible \(visible.location)+\(visible.length) rects [\(rects.joined(separator: " "))] trailing actions \(actions)"
    }
    func shoot(_ name: String) {
        guard let rep = root.bitmapImageRepForCachingDisplay(in: root.bounds) else { return }
        root.cacheDisplay(in: root.bounds, to: rep)
        let path = "\(shotDirectory)/\(layout.rawValue)-\(wrap.rawValue)-\(name).png"
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    #else
    var window: UIWindow? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first
    }
    var root: UIView { window ?? UIView() }
    func open() {}
    var scrollView: UIScrollView? {
        allViews(root).compactMap { $0 as? UIScrollView }.max { $0.contentSize.height < $1.contentSize.height }
    }
    var offset: CGFloat { scrollView?.contentOffset.y ?? 0 }
    func scroll(to y: CGFloat) async {
        guard let scroll = scrollView else { return }
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: y - scroll.adjustedContentInset.top), animated: false)
        await settle(scrollsLong ? 60 : 200)
    }
    func geometry() -> String {
        guard let collection = allViews(root).compactMap({ $0 as? UICollectionView }).first else { return "no collection view" }
        let sections = (0..<collection.numberOfSections).map { collection.numberOfItems(inSection: $0) }
        let cells = collection.visibleCells.sorted { $0.frame.minY < $1.frame.minY }.prefix(8).map { cell in
            String(format: "%.1f+%.1f", cell.frame.minY, cell.frame.height)
        }
        let actions = collection.visibleCells.sorted { $0.frame.minY < $1.frame.minY }.prefix(6).map { cell in
            allViews(cell).map { $0.accessibilityCustomActions?.count ?? 0 }.reduce(0, +) + (cell.accessibilityCustomActions?.count ?? 0)
        }
        return "collection items \(sections) content \(Int(collection.contentSize.height)) offset \(Int(offset)) cells [\(cells.joined(separator: " "))] custom actions \(actions)"
    }
    func shoot(_ name: String) {
        guard let window else { return }
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let path = "\(shotDirectory)/\(layout.rawValue)-\(wrap.rawValue)-\(name).png"
        try? image.pngData()?.write(to: URL(fileURLWithPath: path))
    }
    #endif

    func scrollBy(_ delta: CGFloat) async {
        await scroll(to: offset + delta)
    }

    func jump(to index: Int) async {
        model.scrollTarget = model.items[min(index, model.items.count - 1)].raw
        model.scrollRequest += 1
        await settle(300)
    }

    func phase(_ name: String, _ action: () async -> Void) async {
        Log.events = []
        await action()
        report(name)
    }

    func report(_ name: String) {
        let events = Log.events
        func raws(_ kind: Event.Kind) -> [Int] { events.filter { $0.kind == kind }.map(\.raw) }
        var reset: Set<Int> = []
        var kept: [Int] = []
        for event in events where event.kind == .body {
            if let previous = Log.lastSerial[event.raw] {
                if previous == event.serial { kept.append(event.raw) } else { reset.insert(event.raw) }
            }
            Log.lastSerial[event.raw] = event.serial
        }
        let released = Set(raws(.leaseReleased).filter { $0 >= 0 })
        let remade = Set(raws(.leaseMade).filter { $0 >= 0 })
        let resetWithoutRelease = reset.subtracting(released)
        let resetWithoutRemade = reset.subtracting(remade)
        print("== \(name)")
        print("   bodies \(raws(.body).count) [\(compressed(raws(.body)))] slot bodies \(raws(.slotBody).count) [\(compressed(raws(.slotBody)))]")
        print("   appear [\(compressed(raws(.appear)))]")
        print("   lease made [\(compressed(raws(.leaseMade).filter { $0 >= 0 }))] released [\(compressed(Array(released)))] live \(Log.liveLeases.values.filter { $0 > 0 }.count)")
        print("   state reset [\(compressed(Array(reset)))] reset without lease release \(resetWithoutRelease.count) without new lease \(resetWithoutRemade.count)")
        print("   \(geometry())")
    }

    func mutate(_ change: (inout [Item]) -> Void) async {
        change(&model.items)
        await settle(300)
    }

    func run() async {
        if arguments.contains("atonce") { model.shown = true }
        open()
        await settle(300)
        print("layout \(layout.rawValue) wrap \(wrap.rawValue) rows \(rowCount)\(capturesCounter ? " capture" : "")\(captureKind.isEmpty ? "" : " capture=" + captureKind)")
        if measuresCost {
            await runCost()
        } else if reportsVisible {
            await runVisible()
        } else if scrollsLong {
            await runLong()
        } else {
            await runSemantics()
        }
        print("done")
        exit(0)
    }

    func runSemantics() async {
        await phase("first frame") {
            model.shown = true
            await settle(800)
        }
        shoot("first")
        await phase("nothing changes") { await settle(300) }
        shoot("settled")
        await phase("parent counter changes") {
            model.counter += 1
            await settle(300)
        }
        Fired.changes = []
        await phase("shared tick changes") {
            sharedTick.value += 1; tickPublisher.send(sharedTick.value)
            await settle(300)
        }
        print("   onChange or task fired in [\(compressed(Fired.changes))]")
        for step in 1...4 {
            await phase("scroll by 250, step \(step)") { await scrollBy(250) }
        }
        shoot("scrolled")
        await phase("scroll back to the top") { await scroll(to: 0) }
        await phase("insert at 0") { await mutate { $0.insert(Item(raw: -5), at: 0) } }
        await phase("remove at 0") { await mutate { $0.remove(at: 0) } }
        await phase("scroll to 1000 and back") {
            await scroll(to: 1000)
            await scroll(to: 0)
        }
        await phase("insert at 0 after scrolling") { await mutate { $0.insert(Item(raw: -6), at: 0) } }
        await phase("move the last row to index 1") { await mutate { $0.insert($0.removeLast(), at: 1) } }
        await phase("remove row 3") { await mutate { $0.remove(at: 3) } }
        shoot("edited")
        if layout == .selection || layout == .implicit {
            await phase("select row 2") {
                model.selection = layout == .selection ? 100_002 : 2
                await settle(300)
            }
            shoot("selected")
        }
        if layout == .delete {
            await phase("edit mode") {
                model.editing = true
                await settle(500)
            }
            shoot("editing")
        }
        await phase("scrollTo the row at index \(rowCount / 2)") { await jump(to: rowCount / 2) }
        await phase("scrollTo the row at index 0") { await jump(to: 0) }
        await phase("scrollTo the last row") { await jump(to: rowCount - 1) }
        await phase("scrollTo the row at index 0 again") { await jump(to: 0) }
    }

    func runLong() async {
        await phase("first frame") {
            model.shown = true
            await settle(800)
        }
        await phase("scroll \(longSteps) steps of \(Int(longStride)) with a publish per step") {
            for _ in 0..<longSteps {
                await scrollBy(longStride)
                model.counter += 1
                await settle(20)
            }
        }
        print("   kept rows (live leases of row roots) \(Log.liveLeases.filter { $0.key >= 0 && $0.value > 0 }.count)")
    }

    func runVisible() async {
        await phase("first frame") {
            model.shown = true
            await settle(800)
        }
        for step in 1...3 {
            await phase("publish \(step)") {
                model.counter += 1
                await settle(300)
            }
        }
    }

    func runCost() async {
        let firstStart = threadTime()
        model.shown = true
        await settle(1500)
        let first = threadTime() - firstStart
        var updates: [Double] = []
        for _ in 0..<12 {
            let start = threadTime()
            model.counter += 1
            await settle(120)
            updates.append(threadTime() - start)
        }
        var inserts: [Double] = []
        for step in 0..<8 {
            let start = threadTime()
            model.items.insert(Item(raw: -10 - step), at: 0)
            await settle(150)
            inserts.append(threadTime() - start)
        }
        let jumpStart = threadTime()
        await jump(to: model.items.count - 1)
        await settle(500)
        let jumpLast = threadTime() - jumpStart
        let backStart = threadTime()
        await jump(to: 0)
        await settle(500)
        let back = threadTime() - backStart
        print(String(format: "cost first %.1f update %.1f insert %.1f jump-last %.1f back %.1f ms (thread CPU)", first, median(updates), median(inserts), jumpLast, back))
        print("   bodies so far \(Log.events.filter { $0.kind == .body }.count) live leases \(Log.liveLeases.values.filter { $0 > 0 }.count)")
    }
}

#if os(macOS)
@MainActor
func compareShots(_ first: String, _ second: String) {
    guard let a = NSBitmapImageRep(data: (try? Data(contentsOf: URL(fileURLWithPath: first))) ?? Data()),
          let b = NSBitmapImageRep(data: (try? Data(contentsOf: URL(fileURLWithPath: second))) ?? Data()) else {
        print("cannot read \(first) or \(second)")
        return
    }
    guard a.pixelsWide == b.pixelsWide, a.pixelsHigh == b.pixelsHigh else {
        print("sizes differ \(a.pixelsWide)x\(a.pixelsHigh) vs \(b.pixelsWide)x\(b.pixelsHigh)")
        return
    }
    var differing = 0
    var top = Int.max
    var bottom = -1
    guard let pa = a.bitmapData, let pb = b.bitmapData, a.bytesPerRow == b.bytesPerRow, a.samplesPerPixel == b.samplesPerPixel else {
        print("formats differ")
        return
    }
    let samples = a.samplesPerPixel
    for y in 0..<a.pixelsHigh {
        for x in 0..<a.pixelsWide {
            let offset = y * a.bytesPerRow + x * samples
            var differs = false
            for c in 0..<min(samples, 3) where abs(Int(pa[offset + c]) - Int(pb[offset + c])) > 5 { differs = true }
            if differs {
                differing += 1
                top = min(top, y)
                bottom = max(bottom, y)
            }
        }
    }
    print(differing == 0 ? "identical" : "differ \(differing) pixels, rows \(top)-\(bottom)")
}

@main
enum MacMain {
    static func main() {
        MainActor.assumeIsolated {
            if arguments.count > 3, arguments[1] == "compare" {
                compareShots(arguments[2], arguments[3])
                exit(0)
            }
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            let driver = Driver(model: Model(count: rowCount))
            Task { @MainActor in await driver.run() }
            app.run()
        }
    }
}
#else
@main
struct ListRowsApp: App {
    @State private var model = Model(count: rowCount)
    @State private var started = false

    var body: some Scene {
        WindowGroup {
            Root(model: model)
                .onAppear {
                    guard !started else { return }
                    started = true
                    let driver = Driver(model: model)
                    Task { @MainActor in await driver.run() }
                }
        }
    }
}
#endif
