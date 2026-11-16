import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private let pickerAPI = -30

private func nodes(withAPI api: Int, in root: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == api { found.append(node) }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private let pickerClickProgram = """
import SwiftUI

enum Mode: String, CaseIterable {
    case first, second, third
}

struct ContentView: View {
    @State private var size = 0
    @State private var mode = Mode.first

    var body: some View {
        VStack(spacing: 20) {
            Picker("Size", selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Large").tag(2)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 300)
            Picker("Mode", selection: $mode) {
                ForEach(Mode.allCases, id: \\.self) { mode in
                    Text(mode.rawValue)
                }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        }
        .padding()
        .onChange(of: size) { print("size \\(size)") }
        .onChange(of: mode) { print("mode \\(mode.rawValue)") }
    }
}
"""

@MainActor
func checkPickerClicks() async throws {
    guard case .compiled(let compiled) = compileProgram(source: pickerClickProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let pickers = nodes(withAPI: pickerAPI, in: root).compactMap { $0.int(2) }
    #expect(pickers.count == 2)
    let segmented = try #require(live.frame(ofControl: pickers[0], isAction: false))
    live.click(at: CGPoint(x: segmented.minX + segmented.width * 5 / 6, y: segmented.midY))
    #expect(await live.waitUntilIdle())
    live.click(at: CGPoint(x: segmented.minX + segmented.width / 6, y: segmented.midY))
    #expect(await live.waitUntilIdle())
    let radios = try #require(live.frame(ofControl: pickers[1], isAction: false))
    live.click(at: CGPoint(x: radios.minX + 8, y: radios.minY + radios.height * 5 / 6))
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "size 2\nsize 0\nmode third\n")
    #expect(live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
