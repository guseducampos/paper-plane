import AppKit
import Observation
import SwiftUI

@Observable
final class Site {
    var version = 0
    @ObservationIgnored var node: Node

    init(node: Node) {
        self.node = node
    }
}

struct Node: Equatable {
    var kind: Int
    var text: String = ""
    var number: Int = 0
    var children: [Node] = []
    var site: Site?

    static func == (lhs: Node, rhs: Node) -> Bool {
        lhs.kind == rhs.kind && lhs.text == rhs.text && lhs.number == rhs.number && lhs.children == rhs.children
    }
}

let kText = 0, kFont = 1, kColor = 2, kPadding = 3, kFrame = 4, kVStack = 5, kHStack = 6, kSpacer = 7, kToggle = 8, kForEach = 9, kRow = 10, kButton = 11, kIf = 12

func row(_ number: Int, done: Bool) -> Node {
    let status = Node(kind: kIf, number: done ? 1 : 0, children: [
        Node(kind: kColor, number: done ? 1 : 0, children: [Node(kind: kText, text: done ? "Done" : "Open")])
    ])
    let stack = Node(kind: kHStack, children: [
        Node(kind: kFont, children: [Node(kind: kText, text: "Row \(number)")]),
        Node(kind: kSpacer),
        Node(kind: kToggle, text: "Done", number: done ? 1 : 0),
        status,
    ])
    return Node(kind: kRow, number: number, children: [Node(kind: kPadding, number: 4, children: [stack])])
}

func tree(count: Int, note: String, doneRow: Int) -> Node {
    let rows = (0..<count).map { row($0, done: $0 == doneRow) }
    let stack = Node(kind: kVStack, children: [
        Node(kind: kButton, text: "Add row"),
        Node(kind: kText, text: "Note: \(note)"),
        Node(kind: kForEach, children: rows),
    ])
    return Node(kind: kFrame, number: 360, children: [Node(kind: kPadding, number: 16, children: [stack])])
}

@MainActor
func render(_ node: Node) -> AnyView {
    switch node.kind {
    case kText: return AnyView(Text(node.text))
    case kFont: return AnyView(render(node.children[0]).font(.headline))
    case kColor: return AnyView(render(node.children[0]).foregroundStyle(node.number == 1 ? Color.green : Color.blue))
    case kPadding: return AnyView(render(node.children[0]).padding(CGFloat(node.number)))
    case kFrame: return AnyView(render(node.children[0]).frame(width: CGFloat(node.number)))
    case kVStack: return AnyView(VStack(alignment: .leading) { ChildViews(nodes: node.children) })
    case kHStack: return AnyView(HStack { ChildViews(nodes: node.children) })
    case kSpacer: return AnyView(Spacer())
    case kToggle: return plainRows ? AnyView(Text(node.number == 1 ? "on" : "off")) : AnyView(Toggle(node.text, isOn: .constant(node.number == 1)))
    case kButton: return AnyView(Button(node.text) {})
    case kIf: return AnyView(ChildViews(nodes: node.children).id(node.number))
    case kForEach: return AnyView(ForEach(node.children, id: \.number) { row in ChildViews(nodes: row.children) })
    default: return AnyView(EmptyView())
    }
}

struct ChildViews: View {
    let nodes: [Node]

    var body: some View {
        ForEach(nodes.indices, id: \.self) { index in
            NodeView(node: nodes[index])
        }
    }
}

struct NodeView: View, Equatable {
    let node: Node

    static func == (lhs: NodeView, rhs: NodeView) -> Bool {
        if let left = lhs.node.site, let right = rhs.node.site { return left === right }
        return lhs.node == rhs.node
    }

    var body: some View {
        if let site = node.site {
            let _ = site.version
            render(site.node)
        } else {
            render(node)
        }
    }
}

@MainActor
func siting(_ node: Node, reusing old: Node?) -> Node {
    var result = node
    for index in result.children.indices {
        let previous = old.flatMap { index < $0.children.count ? $0.children[index] : nil }
        result.children[index] = siting(result.children[index], reusing: previous)
    }
    return result
}

@MainActor
func placed(_ node: Node, old: Node?, isChild: Bool, changed: inout Int) -> (Node, Bool) {
    var result = node
    var inlineChanged = old == nil || old?.kind != node.kind || old?.text != node.text || old?.number != node.number || old?.children.count != node.children.count
    let opaque = node.kind == kVStack || node.kind == kHStack || node.kind == kIf || node.kind == kRow
    let rows = node.kind == kForEach
    for index in node.children.indices {
        let previous: Node?
        if rows {
            previous = old?.children.first { $0.number == node.children[index].number }
            if old.map({ index >= $0.children.count || $0.children[index].number != node.children[index].number }) ?? true { inlineChanged = true }
        } else {
            previous = old.flatMap { index < $0.children.count ? $0.children[index] : nil }
        }
        let (child, childChanged) = placed(node.children[index], old: previous, isChild: opaque, changed: &changed)
        result.children[index] = child
        if !opaque && !rows && childChanged { inlineChanged = true }
        if rows && childChanged && child.children.count != (previous?.children.count ?? -1) { inlineChanged = true }
    }
    guard isChild else { return (result, inlineChanged) }
    if let site = old?.site {
        result.site = site
        var stored = result
        stored.site = nil
        site.node = stored
        if inlineChanged {
            site.version += 1
            changed += 1
        }
    } else {
        var stored = result
        stored.site = nil
        result.site = Site(node: stored)
        changed += 1
    }
    return (result, false)
}


protocol ViewConsumer {
    associatedtype Result
    @MainActor func consume<V: View>(_ view: V) -> Result
}

struct Erase: ViewConsumer {
    func consume<V: View>(_ view: V) -> AnyView { AnyView(view) }
}

struct FontConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(view.font(.headline)) }
}

struct ColorConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    let isOn: Bool
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(view.foregroundStyle(isOn ? Color.green : Color.blue)) }
}

struct PaddingConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    let amount: CGFloat
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(view.padding(amount)) }
}

struct FrameConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    let width: CGFloat
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(view.frame(width: width)) }
}

struct VStackConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(VStack(alignment: .leading) { view }) }
}

struct HStackConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(HStack { view }) }
}

struct HeadConsumer<Next: ViewConsumer>: ViewConsumer {
    let rest: ArraySlice<Node>
    let next: Next
    func consume<V: View>(_ view: V) -> Next.Result { typedChildren(rest, TailConsumer(head: view, next: next)) }
}

struct TailConsumer<Head: View, Next: ViewConsumer>: ViewConsumer {
    let head: Head
    let next: Next
    func consume<V: View>(_ view: V) -> Next.Result { next.consume(TupleView((head, view))) }
}

@MainActor
func typedChildren<C: ViewConsumer>(_ nodes: ArraySlice<Node>, _ consumer: C) -> C.Result {
    guard let first = nodes.first else { return consumer.consume(EmptyView()) }
    if nodes.count == 1 { return typed(first, consumer) }
    return typed(first, HeadConsumer(rest: nodes.dropFirst(), next: consumer))
}

@MainActor
func typed<C: ViewConsumer>(_ node: Node, _ consumer: C) -> C.Result {
    switch node.kind {
    case kText: return consumer.consume(Text(node.text))
    case kFont: return typed(node.children[0], FontConsumer(next: consumer))
    case kColor: return typed(node.children[0], ColorConsumer(next: consumer, isOn: node.number == 1))
    case kPadding: return typed(node.children[0], PaddingConsumer(next: consumer, amount: CGFloat(node.number)))
    case kFrame: return typed(node.children[0], FrameConsumer(next: consumer, width: CGFloat(node.number)))
    case kVStack: return typedTuples ? typedChildren(node.children[...], VStackConsumer(next: consumer)) : consumer.consume(VStack(alignment: .leading) { SlotChildren(nodes: node.children) })
    case kHStack: return typedTuples ? typedChildren(node.children[...], HStackConsumer(next: consumer)) : consumer.consume(HStack { SlotChildren(nodes: node.children) })
    case kSpacer: return consumer.consume(Spacer())
    case kToggle: return plainRows ? consumer.consume(Text(node.number == 1 ? "on" : "off")) : consumer.consume(Toggle(node.text, isOn: .constant(node.number == 1)))
    case kButton: return consumer.consume(Button(node.text) {})
    case kIf: return consumer.consume(TypedSlot(node: node.children[0]).id(node.number))
    case kForEach: return consumer.consume(ForEach(node.children, id: \.number) { row in TypedSlot(node: row.children[0]) })
    default: return consumer.consume(EmptyView())
    }
}

struct SlotChildren: View {
    let nodes: [Node]
    var body: some View {
        if !slotTuples {
            ForEach(nodes.indices, id: \.self) { index in
                TypedSlot(node: nodes[index])
            }
        } else {
            switch nodes.count {
            case 0: EmptyView()
            case 1: TypedSlot(node: nodes[0])
            case 2:
                TypedSlot(node: nodes[0])
                TypedSlot(node: nodes[1])
            case 3:
                TypedSlot(node: nodes[0])
                TypedSlot(node: nodes[1])
                TypedSlot(node: nodes[2])
            case 4:
                TypedSlot(node: nodes[0])
                TypedSlot(node: nodes[1])
                TypedSlot(node: nodes[2])
                TypedSlot(node: nodes[3])
            default:
                ForEach(nodes.indices, id: \.self) { index in
                    TypedSlot(node: nodes[index])
                }
            }
        }
    }
}

struct TypedSlot: View, Equatable {
    let node: Node
    var body: some View { typed(node, Erase()) }
}

struct TypedRoot: View {
    let model: ValueModel
    var body: some View { TypedSlot(node: model.root) }
}

@Observable
final class ValueModel {
    var root: Node
    init(root: Node) { self.root = root }
}

struct ValueRoot: View {
    let model: ValueModel
    var body: some View { NodeView(node: model.root) }
}

struct NativeRow: View {
    let number: Int
    let done: Bool

    var body: some View {
        HStack {
            Text("Row \(number)").font(.headline)
            Spacer()
            if plainRows {
                Text(done ? "on" : "off")
            } else {
                Toggle("Done", isOn: .constant(done))
            }
            if done {
                Text("Done").foregroundStyle(.green)
            } else {
                Text("Open").foregroundStyle(.blue)
            }
        }
        .padding(4)
    }
}

@Observable
final class NativeModel {
    var count = 200
    var note = ""
    var doneRow = -1
}

struct NativeRoot: View {
    let model: NativeModel

    var body: some View {
        VStack(alignment: .leading) {
            Button("Add row") {}
            Text("Note: \(model.note)")
            ForEach(0..<model.count, id: \.self) { number in
                NativeRow(number: number, done: number == model.doneRow)
            }
        }
        .padding()
        .frame(width: 360)
    }
}

let typedTuples = !CommandLine.arguments.contains("modifiers")
let slotTuples = CommandLine.arguments.contains("tuples")
let plainRows = CommandLine.arguments.contains("plain")
let fixedHeight = CGFloat(Int(CommandLine.arguments.dropFirst(2).first ?? "0") ?? 0)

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
func show<Content: View>(_ view: Content) -> NSWindow {
    let hosting = NSHostingView(rootView: view)
    let size = fixedHeight > 0 ? NSSize(width: 392, height: fixedHeight) : hosting.fittingSize
    let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: min(size.height, 30000)), styleMask: [.borderless], backing: .buffered, defer: false)
    window.contentView = hosting
    window.animationBehavior = .none
    window.orderFrontRegardless()
    settle(600)
    return window
}

@MainActor
func measure(_ name: String, steps: Int, _ change: (Int) -> Void) {
    var samples: [Double] = []
    for step in 0..<steps {
        let before = threadTime()
        change(step)
        settle(120)
        samples.append(threadTime() - before)
    }
    let sorted = samples.dropFirst(2).sorted()
    let median = sorted[sorted.count / 2]
    print(name.padding(toLength: 44, withPad: " ", startingAt: 0), String(format: "median %7.2f ms   min %7.2f   max %7.2f", median, sorted.first ?? 0, sorted.last ?? 0))
}

@MainActor
func run() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let rows = Int(CommandLine.arguments.dropFirst().first ?? "200") ?? 200
    let steps = 14

    let valueModel = ValueModel(root: tree(count: rows, note: "", doneRow: -1))
    let valueWindow = show(ValueRoot(model: valueModel))
    measure("value tree: note text, same width", steps: steps) { valueModel.root = tree(count: rows, note: $0 % 2 == 0 ? "ab" : "ba", doneRow: -1) }
    measure("value tree: note text", steps: steps) { valueModel.root = tree(count: rows, note: "n\($0)", doneRow: -1) }
    measure("value tree: toggle one row", steps: steps) { valueModel.root = tree(count: rows, note: "", doneRow: $0 % 2 == 0 ? rows / 2 : -1) }
    measure("value tree: add a row", steps: steps) { valueModel.root = tree(count: rows + 1 + $0, note: "", doneRow: -1) }
    valueWindow.close()

    let typedModel = ValueModel(root: tree(count: rows, note: "", doneRow: -1))
    let typedWindow = show(TypedRoot(model: typedModel))
    measure("typed chains: note text, same width", steps: steps) { typedModel.root = tree(count: rows, note: $0 % 2 == 0 ? "ab" : "ba", doneRow: -1) }
    measure("typed chains: note text", steps: steps) { typedModel.root = tree(count: rows, note: "n\($0)", doneRow: -1) }
    measure("typed chains: toggle one row", steps: steps) { typedModel.root = tree(count: rows, note: "", doneRow: $0 % 2 == 0 ? rows / 2 : -1) }
    measure("typed chains: add a row", steps: steps) { typedModel.root = tree(count: rows + 1 + $0, note: "", doneRow: -1) }
    typedWindow.close()

    var changed = 0
    var (current, _) = placed(tree(count: rows, note: "", doneRow: -1), old: nil, isChild: true, changed: &changed)
    let rootSite = current.site
    let siteWindow = show(NodeView(node: current))
    func publish(_ next: Node) {
        var count = 0
        (current, _) = placed(next, old: current, isChild: true, changed: &count)
        changed = count
    }
    measure("sites: note text, same width", steps: steps) { publish(tree(count: rows, note: $0 % 2 == 0 ? "ab" : "ba", doneRow: -1)) }
    measure("sites: note text", steps: steps) { publish(tree(count: rows, note: "n\($0)", doneRow: -1)) }
    print("   sites notified by the last change:", changed)
    measure("sites: toggle one row", steps: steps) { publish(tree(count: rows, note: "", doneRow: $0 % 2 == 0 ? rows / 2 : -1)) }
    print("   sites notified by the last change:", changed)
    measure("sites: add a row", steps: steps) { publish(tree(count: rows + 1 + $0, note: "", doneRow: -1)) }
    print("   sites notified by the last change:", changed)
    siteWindow.close()
    _ = rootSite

    let nativeModel = NativeModel()
    nativeModel.count = rows
    let nativeWindow = show(NativeRoot(model: nativeModel))
    measure("native: nothing changes", steps: steps) { _ in }
    measure("native: note text, same width", steps: steps) { nativeModel.note = $0 % 2 == 0 ? "ab" : "ba" }
    measure("native: note text", steps: steps) { nativeModel.note = "n\($0)" }
    measure("native: toggle one row", steps: steps) { nativeModel.doneRow = $0 % 2 == 0 ? rows / 2 : -1 }
    measure("native: add a row", steps: steps) { nativeModel.count = rows + 1 + $0 }
    nativeWindow.close()
}

MainActor.assumeIsolated { run() }
