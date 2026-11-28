import AppKit
import Observation
import SwiftUI

final class Children: Equatable {
    let nodes: [Node]

    init(_ nodes: [Node]) {
        self.nodes = nodes
    }

    static func == (lhs: Children, rhs: Children) -> Bool {
        lhs === rhs || lhs.nodes == rhs.nodes
    }
}

enum Kind: Equatable {
    case text, image, headline, caption, gray, orange, red, monospaced, verticalPadding, padding, frame, height
    case vstack, hstack, spacer, button, conditional, rows, scroll, field
}

struct Node: Equatable {
    var kind: Kind
    var text = ""
    var number = 0
    var children = Children([])

    init(_ kind: Kind, text: String = "", number: Int = 0, _ children: [Node] = []) {
        self.kind = kind
        self.text = text
        self.number = number
        self.children = Children(children)
    }

    var first: Node { children.nodes[0] }
}

struct Transaction {
    let id: Int
    let title: String
    let category: String
    let amount: Double
}

let titles = ["Coffee", "Groceries", "Rent", "Taxi", "Books", "Cinema", "Pharmacy", "Lunch", "Gym", "Music"]
let categories = ["Food", "Home", "Travel", "Leisure", "Health"]
let transactions = (0..<120).map { index in
    Transaction(id: index, title: titles[(index + 3) % titles.count], category: categories[(index * 3 + 3) % categories.count], amount: Double((index * 37 + 33) % 400) / 4 + 2)
}

func matching(_ query: String) -> [Transaction] {
    guard !query.isEmpty else { return transactions }
    return transactions.filter { $0.title.lowercased().hasPrefix(query) || $0.category.lowercased().hasPrefix(query) }
}

var rowCache: [Int: Node] = [:]

func row(_ item: Transaction, flagged: Bool) -> Node {
    let key = item.id * 2 + (flagged ? 1 : 0)
    if let cached = rowCache[key] { return cached }
    let conditional = Node(.conditional, number: flagged ? 1 : 0, flagged ? [Node(.red, [Node(.image, text: "flag.fill")])] : [])
    let stack = Node(.hstack, [
        Node(.orange, [Node(.image, text: "creditcard")]),
        Node(.vstack, [Node(.headline, [Node(.text, text: item.title)]), Node(.gray, [Node(.caption, [Node(.text, text: item.category)])])]),
        Node(.spacer),
        Node(.monospaced, [Node(.text, text: "\(item.amount)")]),
        Node(.button, text: "Flag"),
        conditional,
    ])
    let node = Node(.verticalPadding, number: item.id, [stack])
    rowCache[key] = node
    return node
}

func screen(query: String, flaggedRow: Int) -> Node {
    let rows = matching(query).map { row($0, flagged: $0.id == flaggedRow) }
    let list = Node(.height, number: 300, [Node(.scroll, [Node(.vstack, [Node(.rows, rows)])])])
    return Node(.frame, number: 560, [Node(.padding, [Node(.vstack, [Node(.field, text: query), list])])])
}

@MainActor
protocol ViewConsumer {
    associatedtype Result
    func take<V: View>(_ view: V) -> Result
}

struct Erase: ViewConsumer {
    func take<V: View>(_ view: V) -> AnyView { AnyView(view) }
}

struct ModifierConsumer<Next: ViewConsumer>: ViewConsumer {
    let node: Node
    let next: Next

    func take<V: View>(_ view: V) -> Next.Result {
        switch node.kind {
        case .headline: next.take(view.font(.headline))
        case .caption: next.take(view.font(.caption))
        case .gray: next.take(view.foregroundStyle(.gray))
        case .orange: next.take(view.foregroundStyle(.orange))
        case .red: next.take(view.foregroundStyle(.red))
        case .monospaced: next.take(view.monospacedDigit())
        case .verticalPadding: next.take(view.padding(.vertical, 2))
        case .padding: next.take(view.padding())
        case .frame: next.take(view.frame(width: CGFloat(node.number)))
        case .height: next.take(view.frame(height: CGFloat(node.number)))
        default: next.take(view)
        }
    }
}

struct HStackConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    func take<V: View>(_ view: V) -> Next.Result { next.take(HStack { view }) }
}

struct VStackConsumer<Next: ViewConsumer>: ViewConsumer {
    let next: Next
    func take<V: View>(_ view: V) -> Next.Result { next.take(VStack(alignment: .leading) { view }) }
}

struct HeadConsumer<Next: ViewConsumer>: ViewConsumer {
    let rest: ArraySlice<Node>
    let next: Next
    func take<V: View>(_ view: V) -> Next.Result { typedChildren(rest, TailConsumer(head: view, next: next)) }
}

struct TailConsumer<Head: View, Next: ViewConsumer>: ViewConsumer {
    let head: Head
    let next: Next
    func take<V: View>(_ view: V) -> Next.Result { next.take(TupleView((head, view))) }
}

@MainActor
func typedChildren<C: ViewConsumer>(_ nodes: ArraySlice<Node>, _ consumer: C) -> C.Result {
    guard let first = nodes.first else { return consumer.take(EmptyView()) }
    if nodes.count == 1 { return build(first, consumer) }
    return build(first, HeadConsumer(rest: nodes.dropFirst(), next: consumer))
}

let typedChildrenShape = CommandLine.arguments.contains("typed")

@MainActor
func build<C: ViewConsumer>(_ node: Node, _ consumer: C) -> C.Result {
    switch node.kind {
    case .text: return consumer.take(Text(node.text))
    case .image: return consumer.take(Image(systemName: node.text))
    case .spacer: return consumer.take(Spacer())
    case .button: return consumer.take(Button(node.text) {})
    case .field: return consumer.take(TextField("Search", text: .constant(node.text)))
    case .conditional: return consumer.take(Branches(node: node))
    case .rows: return consumer.take(ForEach(node.children.nodes, id: \.number) { Slot(node: $0) })
    case .scroll: return consumer.take(ScrollView { Slot(node: node.first) })
    case .vstack:
        guard typedChildrenShape else { return consumer.take(VStack(alignment: .leading) { SlotGroup(nodes: node.children.nodes) }) }
        return typedChildren(node.children.nodes[...], VStackConsumer(next: consumer))
    case .hstack:
        guard typedChildrenShape else { return consumer.take(HStack { SlotGroup(nodes: node.children.nodes) }) }
        return typedChildren(node.children.nodes[...], HStackConsumer(next: consumer))
    default: return build(node.first, ModifierConsumer(node: node, next: consumer))
    }
}

struct Branches: View {
    let node: Node

    var body: some View {
        if node.number == 0 {
            SlotGroup(nodes: node.children.nodes)
        } else {
            SlotGroup(nodes: node.children.nodes)
        }
    }
}

struct SlotGroup: View {
    let nodes: [Node]

    var body: some View {
        switch nodes.count {
        case 0: EmptyView()
        case 1: Slot(node: nodes[0])
        case 2:
            Slot(node: nodes[0])
            Slot(node: nodes[1])
        case 3:
            Slot(node: nodes[0])
            Slot(node: nodes[1])
            Slot(node: nodes[2])
        case 4:
            Slot(node: nodes[0])
            Slot(node: nodes[1])
            Slot(node: nodes[2])
            Slot(node: nodes[3])
        case 5:
            Slot(node: nodes[0])
            Slot(node: nodes[1])
            Slot(node: nodes[2])
            Slot(node: nodes[3])
            Slot(node: nodes[4])
        case 6:
            Slot(node: nodes[0])
            Slot(node: nodes[1])
            Slot(node: nodes[2])
            Slot(node: nodes[3])
            Slot(node: nodes[4])
            Slot(node: nodes[5])
        default:
            ForEach(nodes.indices, id: \.self) { Slot(node: nodes[$0]) }
        }
    }
}

struct Slot: View, Equatable {
    let node: Node
    var body: some View { build(node, Erase()) }
}

@Observable
final class TreeModel {
    var root: Node
    init(root: Node) { self.root = root }
}

struct TreeRoot: View {
    let model: TreeModel
    var body: some View { Slot(node: model.root) }
}

struct NativeRow: View {
    let item: Transaction
    let flagged: Bool

    var body: some View {
        HStack {
            Image(systemName: "creditcard").foregroundStyle(.orange)
            VStack(alignment: .leading) {
                Text(item.title).font(.headline)
                Text(item.category).font(.caption).foregroundStyle(.gray)
            }
            Spacer()
            Text("\(item.amount)").monospacedDigit()
            Button("Flag") {}
            if flagged {
                Image(systemName: "flag.fill").foregroundStyle(.red)
            }
        }
        .padding(.vertical, 2)
    }
}

@Observable
final class NativeModel {
    var query = ""
    var flaggedRow = -1
}

struct NativeRoot: View {
    let model: NativeModel

    var body: some View {
        VStack(alignment: .leading) {
            TextField("Search", text: .constant(model.query))
            ScrollView {
                VStack(alignment: .leading) {
                    ForEach(matching(model.query), id: \.id) { item in
                        NativeRow(item: item, flagged: item.id == model.flaggedRow)
                    }
                }
            }
            .frame(height: 300)
        }
        .padding()
        .frame(width: 560)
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

let fittedHeight = CommandLine.arguments.contains("fit")

@MainActor
func show<Content: View>(_ view: Content) -> NSWindow {
    let hosting = NSHostingView(rootView: view)
    let size = fittedHeight ? hosting.fittingSize : NSSize(width: 592, height: 400)
    let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height), styleMask: [.borderless], backing: .buffered, defer: false)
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
    let measured = Array(samples.dropFirst(2))
    let forward = measured.enumerated().filter { $0.offset % 2 == 0 }.map(\.element).sorted()
    let back = measured.enumerated().filter { $0.offset % 2 == 1 }.map(\.element).sorted()
    print(name.padding(toLength: 40, withPad: " ", startingAt: 0), String(format: "change %7.2f ms   change back %7.2f ms", forward[forward.count / 2], back[back.count / 2]))
}

@MainActor
func run() {
    NSApplication.shared.setActivationPolicy(.accessory)
    let steps = 16
    let shape = typedChildrenShape ? "typed children" : "slots"
    let model = TreeModel(root: screen(query: "", flaggedRow: -1))
    let window = show(TreeRoot(model: model))
    measure("\(shape): search keystroke", steps: steps) { model.root = screen(query: $0 % 2 == 0 ? "c" : "", flaggedRow: -1) }
    measure("\(shape): flag one row", steps: steps) { model.root = screen(query: "", flaggedRow: $0 % 2 == 0 ? 5 : -1) }
    window.close()
    let native = NativeModel()
    let nativeWindow = show(NativeRoot(model: native))
    measure("native: search keystroke", steps: steps) { native.query = $0 % 2 == 0 ? "c" : "" }
    measure("native: flag one row", steps: steps) { native.flaggedRow = $0 % 2 == 0 ? 5 : -1 }
    nativeWindow.close()
}

MainActor.assumeIsolated { run() }
