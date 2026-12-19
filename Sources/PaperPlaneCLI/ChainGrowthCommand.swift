import AppKit
import Engine
import EngineSwiftUI
import Foundation
import SwiftUI

private let chainBases = [
    "Text(\"t\")",
    "Image(systemName: \"star\")",
    "VStack { Text(\"a\") }",
    "HStack { Text(\"a\"); Text(\"b\") }",
    "Circle()",
    "Rectangle()",
]

private let chainModifiers = [
    ".padding(1)", ".padding(.horizontal, 2)", ".opacity(0.5)", ".frame(width: 40)", ".frame(maxWidth: 80)",
    ".background(Color.red)", ".foregroundStyle(.blue)", ".font(.headline)", ".border(Color.gray)", ".clipShape(Capsule())",
    ".shadow(radius: 1)", ".blur(radius: 0.5)", ".rotationEffect(.degrees(5))", ".scaleEffect(1.1)", ".offset(x: 1)",
    ".tint(.green)", ".overlay(Text(\"o\"))", ".disabled(false)", ".allowsHitTesting(true)", ".contentShape(Rectangle())",
    ".compositingGroup()", ".zIndex(1)", ".layoutPriority(1)", ".fixedSize()", ".lineLimit(1)",
    ".multilineTextAlignment(.center)", ".help(\"h\")", ".accessibilityLabel(\"a\")", ".saturation(0.5)", ".brightness(0.1)",
    ".contrast(1.1)", ".grayscale(0.2)", ".hueRotation(.degrees(10))", ".colorMultiply(.yellow)", ".clipped()",
    ".mask(Rectangle())", ".labelsHidden()", ".controlSize(.small)", ".textCase(.uppercase)", ".background(.thinMaterial)",
    ".buttonStyle(.bordered)", ".buttonStyle(.plain)", ".buttonStyle(.borderless)", ".toggleStyle(.switch)", ".toggleStyle(.checkbox)",
    ".labelStyle(.iconOnly)", ".labelStyle(.titleOnly)", ".background(Color.red, in: Capsule())", ".background(Color.red, in: Circle())",
    ".background(Color.red, in: RoundedRectangle(cornerRadius: 4))", ".clipShape(Circle())", ".contentShape(Capsule())",
]

private struct ChainRandom {
    var state: UInt64

    mutating func next(_ bound: Int) -> Int {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Int((state >> 33) % UInt64(bound))
    }
}

private func distinctChains(_ count: Int, length fixedLength: Int?, seed: UInt64) -> [String] {
    var random = ChainRandom(state: seed)
    var seen = Set<String>()
    var chains: [String] = []
    while chains.count < count {
        let length = fixedLength ?? 1 + random.next(8)
        let chain = chainBases[random.next(chainBases.count)] + (0..<length).map { _ in chainModifiers[random.next(chainModifiers.count)] }.joined()
        if seen.insert(chain).inserted {
            chains.append(chain)
        }
    }
    return chains
}

private func chainProgram(_ chain: String) -> String {
    "import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        \(chain)\n    }\n}\n"
}

@MainActor
private func chainNode(_ chain: String) -> ViewNode? {
    guard case .compiled(let compiled) = compileProgram(source: chainProgram(chain)),
          case .rendered(let node) = evaluateRootView(compiled).outcome else { return nil }
    return node
}

@MainActor
private final class ChainHost {
    let window: NSWindow
    let host: NSHostingView<AnyView>

    init() {
        host = NSHostingView(rootView: AnyView(EmptyView()))
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 200, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
        window.animationBehavior = .none
        window.contentView = host
        window.orderFrontRegardless()
    }

    func draw(_ node: ViewNode) -> Double {
        let start = ContinuousClock.now
        host.rootView = AnyView(InterpretedView(node: node))
        host.layoutSubtreeIfNeeded()
        host.display()
        return perfMilliseconds(start.duration(to: .now)) * 1000
    }
}

private func chainMedian(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
}

@MainActor
func chainGrowth(count: Int, length: Int?) -> Int32 {
    perfStartApplication()
    let nodes = distinctChains(count, length: length, seed: 46).compactMap { chain in chainNode(chain).map { (chain, $0) } }
    guard nodes.count > 2 else {
        printError("paperplane chains needs more than two programs that compile; \(nodes.count) of \(count) did")
        return 2
    }
    let host = ChainHost()
    _ = host.draw(nodes[0].1)
    _ = host.draw(nodes[1].1)
    let before = perfOwnUsage().footprint
    var first: [Double] = []
    for (_, node) in nodes.dropFirst(2) {
        first.append(host.draw(node))
    }
    let afterFirst = perfOwnUsage().footprint
    var seen: [Double] = []
    for (_, node) in nodes.dropFirst(2) {
        seen.append(host.draw(node))
    }
    let afterSeen = perfOwnUsage().footprint
    let measured = Double(first.count)
    print("shape \(BridgeShape.processDefault == .typed ? "typed" : "erased")")
    print("chains \(first.count) of \(count) accepted, typed chain signatures admitted \(TypedChainBudget.count) for \(TypedChainBudget.spent) budget units")
    let growth = (Double(afterFirst) - Double(before)) / 1024
    print(String(format: "footprint growth over first draws: %.1f KB in all, %.2f KB per chain", growth, growth / measured))
    print(String(format: "footprint growth over second draws: %.1f KB", (Double(afterSeen) - Double(afterFirst)) / 1024))
    print(String(format: "draw of a never-seen chain: median %.1f us, mean %.1f us", chainMedian(first), first.reduce(0, +) / measured))
    print(String(format: "draw of a seen chain: median %.1f us, mean %.1f us", chainMedian(seen), seen.reduce(0, +) / measured))
    host.window.close()
    return 0
}

@MainActor
func programFootprint(listPath: String) -> Int32 {
    perfStartApplication()
    guard let list = try? String(contentsOfFile: listPath, encoding: .utf8) else {
        printError("cannot read \(listPath)")
        return 2
    }
    let host = ChainHost()
    let start = perfOwnUsage().footprint
    var drawn = 0
    var exhaustedAt: Int?
    for path in list.split(separator: "\n").map(String.init) where !path.isEmpty {
        guard let source = try? String(contentsOfFile: path, encoding: .utf8),
              case .compiled(let compiled) = compileProgram(source: source),
              case .rendered(let node) = evaluateRootView(compiled).outcome else { continue }
        let spentBefore = TypedChainBudget.spent
        _ = host.draw(node)
        drawn += 1
        if exhaustedAt == nil, TypedChainBudget.spent + TypedChainBudget.maximumRegionNodes > TypedChainBudget.limit, TypedChainBudget.spent >= spentBefore {
            exhaustedAt = drawn
        }
    }
    host.window.close()
    let growth = (Double(perfOwnUsage().footprint) - Double(start)) / 1024
    print("shape \(BridgeShape.processDefault)")
    print(String(format: "programs drawn %d, footprint growth %.1f KB in all, %.1f KB per program", drawn, growth, growth / Double(max(drawn, 1))))
    print("typed signatures \(TypedChainBudget.count), budget units \(TypedChainBudget.spent) of \(TypedChainBudget.limit), budget nearly spent after program \(exhaustedAt.map(String.init) ?? "none")")
    return 0
}
