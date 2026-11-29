@testable import Engine
import EngineBytecode
@testable import EngineSwiftUI
import EngineVM
import SwiftUI
import Testing
import ViewSnapshot

private func stackProgram(_ body: String, declarations: String = "") -> String {
    """
    import SwiftUI

    \(declarations)
    struct ContentView: View {
        var body: some View {
            \(body)
        }
    }
    """
}

private enum StackTestFailure: Error {
    case rejected(String)
}

@MainActor
private func stackRoot(_ body: String, declarations: String = "") throws -> ViewNode {
    guard case .compiled(let compiled) = compileProgram(source: stackProgram(body, declarations: declarations)),
          case .rendered(let node) = evaluateRootView(compiled).outcome else {
        throw StackTestFailure.rejected(String(body.prefix(120)))
    }
    return node
}

@MainActor
private func stackContext(_ shape: BridgeShape) -> RenderContext {
    var context = RenderContext(design: DesignTokens(), owner: RenderOwner(), perform: { _ in }, write: { _, _ in })
    context.erasesEachNode = shape == .erased
    context.typesChildren = shape == .typedChildren
    return context
}

@MainActor
private func wholeStack(building node: ViewNode, _ shape: BridgeShape) -> UInt {
    var base = 0
    let top = withUnsafeMutablePointer(to: &base) { UInt(bitPattern: $0) }
    StackProbe.deepest = .max
    StackProbe.isRecording = true
    defer { StackProbe.isRecording = false }
    _ = renderView(node, stackContext(shape))
    return top - min(top, StackProbe.deepest)
}

private let filler = Array(repeating: "HStack { " + Array(repeating: "Text(\"a\")", count: 6).joined(separator: "; ") + " }", count: 2).joined(separator: "; ")

private func nested(_ depth: Int, _ wrap: (String) -> String) -> String {
    (0..<depth).reduce("Text(\"x\")") { inner, _ in wrap(inner) }
}

private let widestRegionOfControls = "VStack { " + Array(repeating: "HStack { " + Array(repeating: "Button(\"b\") { }", count: 7).joined(separator: "; ") + " }", count: 2).joined(separator: "; ") + " }"

private let regionOfChainedControls = "VStack { " + Array(repeating: "HStack { " + Array(repeating: "Button(\"b\") { }.buttonStyle(.bordered).padding(1)", count: 2).joined(separator: "; ") + " }", count: 2).joined(separator: "; ") + " }"

private let worstPrograms: [(name: String, body: String)] = [
    ("127 paddings", "Text(\"a\")" + String(repeating: ".padding(1)", count: 127)),
    ("127 bordered button styles", "Button(\"b\") { }" + String(repeating: ".buttonStyle(.bordered)", count: 127)),
    ("93 nested overlays", nested(93) { "Text(\"x\").overlay(\($0))" }),
    ("63 overlays wrapped by a padding", nested(63) { "Text(\"x\").overlay(\($0)).padding(1)" }),
    ("92 section headers", nested(92) { "Section(header: \($0)) { Text(\"r\") }" }),
    ("92 section headers in a list", "List { " + nested(92) { "Section(header: \($0)) { Text(\"r\") }" } + " }"),
    ("60 nested stacks", nested(60) { "VStack { Text(\"a\"); \($0) }" }),
    ("the widest region of controls", widestRegionOfControls),
    ("80 overlays around the widest region", (0..<80).reduce(widestRegionOfControls) { inner, _ in "Text(\"x\").overlay(\(inner))" }),
    ("45 regions around overlays", nested(45) { "VStack { \(filler); Text(\"a\").overlay(\($0)) }" }),
    ("45 regions around backgrounds", nested(45) { "VStack { \(filler); Text(\"a\").background(\($0)) }" }),
    ("45 regions around masks", nested(45) { "VStack { \(filler); Text(\"a\").mask(\($0)) }" }),
    ("45 regions around section headers", nested(45) { "VStack { \(filler); Section(header: \($0)) { Text(\"r\") } }" }),
    ("125 bordered styles around the widest region", widestRegionOfControls + String(repeating: ".buttonStyle(.bordered)", count: 125)),
    ("120 bordered styles around a region of chained controls", regionOfChainedControls + String(repeating: ".buttonStyle(.bordered)", count: 120)),
    ("127 full frames", "Text(\"a\")" + String(repeating: ".frame(minWidth: 1, idealWidth: 2, maxWidth: 3, minHeight: 1, idealHeight: 2, maxHeight: 3, alignment: .center)", count: 127)),
    ("127 shadows", "Text(\"a\")" + String(repeating: ".shadow(color: .red, radius: 1, x: 1, y: 1)", count: 127)),
    ("127 capsule backgrounds", "Text(\"a\")" + String(repeating: ".background(.red, in: Capsule())", count: 127)),
    ("40 chained overlays", nested(40) { "Text(\"x\").overlay(\($0)).buttonStyle(.bordered).padding(1)" }),
    ("6 regions under cut chains", nested(6) { "VStack { \(filler); \($0)" + String(repeating: ".padding(1)", count: 17) + " }" }),
]

private let levelStructs: String = (0..<60).map { index in
    let inner = index == 59 ? "Text(\"x\")" : "Level\(index + 1)()"
    return "struct Level\(index): View {\n    var body: some View {\n        VStack { \(filler); Text(\"a\").overlay(\(inner)) }\n    }\n}\n"
}.joined(separator: "\n")

#if DEBUG
private let maximumWholeStack: UInt = 250_000
#else
private let maximumWholeStack: UInt = 180_000
#endif

@MainActor
@Test("The worst programs the limits allow build within an absolute whole-stack budget in every shape")
func worstProgramsStayWithinTheWholeStackBudget() throws {
    for program in worstPrograms {
        let node = try stackRoot(program.body)
        for shape in [BridgeShape.typed, .erased, .typedChildren] {
            let depth = wholeStack(building: node, shape)
            print("whole stack for \(program.name), \(shape): \(depth) bytes")
            #expect(depth > 0 && depth < maximumWholeStack, "\(program.name), \(shape): \(depth) bytes")
        }
    }
}

@MainActor
@Test("Sixty view structs each holding a typed region around an overlay build and draw in every shape")
func sixtyViewStructsOfRegionsDraw() throws {
    let node = try stackRoot("Level0()", declarations: levelStructs)
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        let depth = wholeStack(building: node, shape)
        print("whole stack for 60 view structs of regions around overlays, \(shape): \(depth) bytes")
        #expect(depth > 0 && depth < maximumWholeStack, "\(shape): \(depth) bytes")
        #expect(snapshotPNG(of: InterpretedView(node: node, bridgeShape: shape)) != nil)
    }
    let worst = try stackRoot(widestRegionOfControls + String(repeating: ".buttonStyle(.bordered)", count: 125))
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        #expect(snapshotPNG(of: InterpretedView(node: worst, bridgeShape: shape)) != nil)
    }
    let deep = try stackRoot(nested(45) { "VStack { \(filler); Text(\"a\").overlay(\($0)) }" })
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        #expect(snapshotPNG(of: InterpretedView(node: deep, bridgeShape: shape)) != nil)
    }
}

private func slotBodyType(_ view: some View) -> String {
    guard let erased = (view as Any) as? AnyView,
          let storage = Mirror(reflecting: erased).children.first(where: { $0.label == "storage" })?.value else { return "not an AnyView" }
    let name = String(describing: type(of: storage))
    return name.hasPrefix("AnyViewStorage<") ? String(name.dropFirst("AnyViewStorage<".count).dropLast()) : name
}

@MainActor
@Test("A NodeView made with tokens inside a typed region builds its node directly, the same in debug and release")
func nodeViewsStartOutsideARegion() throws {
    let text = try stackRoot("Text(\"r\")")
    var inside = stackContext(.typedChildren)
    inside.typedRegionLevel = 1
    #expect(slotBodyType(NodeView(node: text, tokens: inside).body) == "Text")
    let row = try stackRoot("VStack { ForEach(0..<2, id: \\.self) { index in Text(\"\\(index)\") } }")
    #expect(slotBodyType(NodeView(node: row, tokens: inside).body).hasPrefix("VStack<"))
}

private let worstLazyRow = "VStack { Text(\"r\\(number)\")" + String(repeating: ".padding(1)", count: 110) + " }"

private let worstLazyProgram = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(0..<5000, id: \\.self) { number in
                    \(nested(4) { "VStack { Text(\"a\"); \($0) }" }.replacingOccurrences(of: "Text(\"x\")", with: worstLazyRow))
                }
            }
        }
        .frame(width: 300, height: 300)
    }
}
"""

private let lazyRowStackBytes = 512 * 1024

private final class LazyRowBuildOnASmallStack: @unchecked Sendable {
    private let compiled: CompiledProgram
    private(set) var root: ViewNode?
    private(set) var spliced: ViewNode?
    private(set) var built = false
    private(set) var leaks: LeakReport?
    private let done = DispatchSemaphore(value: 0)

    init(_ compiled: CompiledProgram) {
        self.compiled = compiled
    }

    func run() {
        let thread = Thread { [self] in
            buildTheThirdRowWithOneMachineOnThisThread()
            done.signal()
        }
        thread.stackSize = lazyRowStackBytes
        thread.start()
        done.wait()
    }

    private func buildTheThirdRowWithOneMachineOnThisThread() {
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        defer { leaks = session.close() }
        guard case .rendered(let first) = session.outcome, let site = lazySiteOf(first) else { return }
        root = first
        let machine = session.machine
        let generation = machine.leaseLazyRow(site: site, key: .number(3), index: 3, holder: LazyRowHolder(), freeing: true)
        guard case .built = machine.buildLazyRow(LazyRowRequest(site: site, index: 3, key: .number(3), generation: generation), allowingSteps: maximumLazyRowSteps) else { return }
        built = true
        spliced = machine.splicingLazyRows(into: first)
    }
}

@MainActor
@Test("The deepest row a lazy stack allows builds on demand within a 512 KiB stack, as much as a thread other than the main one has, and the eager part and the realized row each draw within the whole-stack budget")
func theDeepestLazyRowBuildsWithinASmallStack() throws {
    guard case .compiled(let compiled) = compileProgram(source: worstLazyProgram) else {
        Issue.record("the worst lazy program was rejected")
        return
    }
    let build = LazyRowBuildOnASmallStack(compiled)
    build.run()
    #expect(build.built)
    #expect(build.leaks == LeakReport(liveObjects: 0, liveBytes: 0))
    let root = try #require(build.root)
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        let depth = wholeStack(building: root, shape)
        #expect(depth > 0 && depth < maximumWholeStack, "\(shape): \(depth) bytes")
    }
    let spliced = try #require(build.spliced)
    let row = try #require(lazyRowsOf(spliced).first)
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        let rootDepth = wholeStack(building: spliced, shape)
        #expect(rootDepth > 0 && rootDepth < maximumWholeStack, "\(shape): the root holding the row took \(rootDepth) bytes")
        for child in row.views(1) {
            let rowDepth = wholeStack(building: child, shape)
            #expect(rowDepth > 0 && rowDepth < maximumWholeStack, "\(shape): the realized row took \(rowDepth) bytes")
        }
    }
}

private func lazyRowsOf(_ node: ViewNode) -> [ViewNode] {
    if node.api == lazyRowsViewAPI { return node.views(5) }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?: let rows = lazyRowsOf(child); if !rows.isEmpty { return rows }
        case .views(let children)?: for child in children { let rows = lazyRowsOf(child); if !rows.isEmpty { return rows } }
        default: break
        }
    }
    return []
}

private func lazySiteOf(_ node: ViewNode) -> Int? {
    if node.api == lazyRowsViewAPI { return node.int(3) }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?: if let found = lazySiteOf(child) { return found }
        case .views(let children)?: for child in children { if let found = lazySiteOf(child) { return found } }
        default: break
        }
    }
    return nil
}
