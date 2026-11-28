import Engine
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
    ("6 regions under cut chains", nested(6) { "VStack { \(filler); \($0)" + String(repeating: ".padding(1)", count: 17) + " }" }),
]

private let levelStructs: String = (0..<60).map { index in
    let inner = index == 59 ? "Text(\"x\")" : "Level\(index + 1)()"
    return "struct Level\(index): View {\n    var body: some View {\n        VStack { \(filler); Text(\"a\").overlay(\(inner)) }\n    }\n}\n"
}.joined(separator: "\n")

#if DEBUG
private let maximumWholeStack: UInt = 400_000
#else
private let maximumWholeStack: UInt = 260_000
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
    let deep = try stackRoot(nested(45) { "VStack { \(filler); Text(\"a\").overlay(\($0)) }" })
    for shape in [BridgeShape.typed, .erased, .typedChildren] {
        #expect(snapshotPNG(of: InterpretedView(node: deep, bridgeShape: shape)) != nil)
    }
}
