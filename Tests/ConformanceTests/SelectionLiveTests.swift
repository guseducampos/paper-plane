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
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let presentationLayerAPI = -32

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func action(labeled label: String, in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        let ownTexts = node.arguments.compactMap { argument -> String? in
            if case .string(let text)? = argument { return text }
            return nil
        }
        if ownTexts.contains(label), let id = node.arguments.compactMap({ argument -> Int? in
            if case .action(let id)? = argument { return id }
            return nil
        }).first {
            found = id
        }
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

private let presentationProgram = """
import SwiftUI

struct Editor: View {
    @Environment(\\.dismiss) private var dismiss
    @State private var count = 0

    var body: some View {
        VStack {
            Text("Count \\(count)")
            Button("Add") {
                count += 1
                print("count \\(count)")
            }
            Button("Done") { dismiss() }
        }
        .padding()
        .onAppear { print("editor appears") }
        .onDisappear { print("editor disappears") }
    }
}

struct ContentView: View {
    @State private var editing = false
    @State private var asking = false
    @State private var choosing = false
    @State private var peeking = false

    var body: some View {
        VStack {
            Button("Edit") { editing = true }
            Button("Ask") { asking = true }
            Button("Choose") { choosing = true }
            Button("Peek") { peeking = true }
        }
        .frame(width: 420, height: 320)
        .sheet(isPresented: $editing, onDismiss: { print("sheet dismissed") }) {
            Editor()
        }
        .alert("Note", isPresented: $asking) {
        }
        .confirmationDialog("Pick", isPresented: $choosing) {
            Button("Red") { print("red while \\(choosing)") }
        }
        .popover(isPresented: $peeking) {
            Text("Peek").padding()
        }
        .onChange(of: asking) { print("asking \\(asking)") }
        .onChange(of: peeking) { print("peeking \\(peeking)") }
    }
}
"""

@MainActor
private func press(_ label: String, in live: LiveProgram) async throws {
    let root = try #require(live.model.node)
    let id = try #require(action(labeled: label, in: root), "no button \(label)")
    #expect(live.perform(.press(0), onControl: id), "\(label) could not be clicked")
    #expect(await live.waitUntilIdle())
}

@MainActor
private func closeOfTopLayer(in live: LiveProgram) throws -> Int {
    let root = try #require(live.model.node)
    return try #require(nodes(withAPI: presentationLayerAPI, in: root).last).action(3)
}

@MainActor
func checkPresentationsInsideTheProgram() async throws {
    guard case .compiled(let compiled) = compileProgram(source: presentationProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    try await press("Edit", in: live)
    try await press("Add", in: live)
    try await press("Add", in: live)
    #expect(!live.windowHasSheetOrChild)
    try await press("Done", in: live)
    let first = live.session.takeOutput()
    #expect(first.hasPrefix("editor appears\ncount 1\ncount 2\n"), "printed \(first)")
    #expect(first.contains("editor disappears\n") && first.contains("sheet dismissed\n"), "printed \(first)")
    try await press("Edit", in: live)
    try await press("Add", in: live)
    try await press("Done", in: live)
    let second = live.session.takeOutput()
    #expect(second.hasPrefix("editor appears\ncount 1\n"), "the sheet's state did not start fresh: \(second)")
    try await press("Ask", in: live)
    #expect(live.perform(.press(0), onControl: try closeOfTopLayer(in: live)), "the alert's OK button could not be clicked")
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "asking true\nasking false\n")
    try await press("Choose", in: live)
    try await press("Red", in: live)
    #expect(live.session.takeOutput() == "red while true\n")
    try await press("Choose", in: live)
    #expect(live.perform(.press(0), onControl: try closeOfTopLayer(in: live)), "the dialog's Cancel button could not be clicked")
    #expect(await live.waitUntilIdle())
    #expect(nodes(withAPI: presentationLayerAPI, in: try #require(live.model.node)).isEmpty)
    try await press("Peek", in: live)
    let bounds = live.contentBounds
    live.click(at: CGPoint(x: bounds.minX + 4, y: bounds.maxY - 4))
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "peeking true\npeeking false\n")
    #expect(live.windowTitle.isEmpty)
    #expect(!live.windowHasToolbar)
    #expect(!live.windowHasSheetOrChild)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let selectionListAPI = -34

private let listClickProgram = """
import SwiftUI

struct Row: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var selected: Int?
    let rows = [Row(id: 10, name: "Ten"), Row(id: 20, name: "Twenty"), Row(id: 30, name: "Thirty")]

    var body: some View {
        List(rows, selection: $selected) { row in
            Text(row.name)
        }
        .listStyle(.plain)
        .frame(width: 200, height: 200)
        .onChange(of: selected) { print("selected \\(selected ?? 0)") }
    }
}
"""

@MainActor
func checkListSelectionClicks() async throws {
    guard case .compiled(let compiled) = compileProgram(source: listClickProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let list = try #require(nodes(withAPI: selectionListAPI, in: root).first?.int(2))
    let frame = try #require(live.frame(ofControl: list, isAction: false))
    live.click(at: CGPoint(x: frame.midX, y: frame.minY + 12))
    #expect(await live.waitUntilIdle())
    live.click(at: CGPoint(x: frame.midX, y: frame.minY + 12 + 24 * 2))
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "selected 10\nselected 30\n")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let smallRootProgram = """
import SwiftUI

struct ContentView: View {
    @State private var peeking = true

    var body: some View {
        Button("Peek") { peeking = true }
            .popover(isPresented: $peeking) {
                VStack {
                    Text("A card wider than the button that presents it")
                    Button("Inside") { print("inside") }
                }
                .padding()
            }
            .onChange(of: peeking) { print("peeking \\(peeking)") }
    }
}
"""

@MainActor
func checkPresentationCoversTheWholeProgram() async throws {
    guard case .compiled(let compiled) = compileProgram(source: smallRootProgram), let live = LiveProgram(compiled, hostFrame: CGSize(width: 420, height: 320)) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let bounds = live.contentBounds
    let root = try #require(live.model.node)
    let inside = try #require(action(labeled: "Inside", in: root))
    let card = try #require(live.frame(ofControl: inside, isAction: true))
    #expect(card.width > 20 && card.height > 10, "the card's button was squeezed to \(card)")
    #expect(bounds.contains(CGPoint(x: card.midX, y: card.midY)), "the card's button at \(card) is outside the program at \(bounds)")
    #expect(live.perform(.press(0), onControl: inside), "the card's button could not be clicked")
    #expect(await live.waitUntilIdle())
    live.click(at: CGPoint(x: bounds.minX + 4, y: bounds.maxY - 4))
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "inside\npeeking false\n")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let topLeadingRootProgram = """
import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        Button("Show") { showing = true }
            .sheet(isPresented: $showing) {
                Button("Close") { showing = false }
            }
    }
}
"""

@MainActor
func checkOpeningAPresentationLeavesTheRootInPlace() async throws {
    guard case .compiled(let compiled) = compileProgram(source: topLeadingRootProgram),
        let live = LiveProgram(compiled, hostFrame: CGSize(width: 420, height: 320), hostAlignment: .topLeading)
    else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let show = try #require(action(labeled: "Show", in: root))
    let before = try #require(live.frame(ofControl: show, isAction: true))
    #expect(live.perform(.press(0), onControl: show))
    #expect(await live.waitUntilIdle())
    let opened = try #require(live.model.node)
    #expect(action(labeled: "Close", in: opened) != nil, "the sheet did not open")
    let after = try #require(live.frame(ofControl: show, isAction: true))
    #expect(before == after, "the root view moved from \(before) to \(after) when the sheet opened")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let severalRowsProgram = """
import SwiftUI

struct Row: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var selected: Set<Int> = [20]
    let rows = [Row(id: 10, name: "Ten"), Row(id: 20, name: "Twenty"), Row(id: 30, name: "Thirty")]

    var body: some View {
        List(rows, selection: $selected) { row in
            Text(row.name)
        }
        .listStyle(.plain)
        .frame(width: 200, height: 200)
        .onChange(of: selected) { print("selected \\(selected.sorted())") }
    }
}
"""

@MainActor
func checkListOfSeveralRowsClicks() async throws {
    guard case .compiled(let compiled) = compileProgram(source: severalRowsProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let list = try #require(nodes(withAPI: selectionListAPI, in: root).first?.int(2))
    let frame = try #require(live.frame(ofControl: list, isAction: false))
    live.click(at: CGPoint(x: frame.midX, y: frame.minY + 12))
    #expect(await live.waitUntilIdle())
    live.click(at: CGPoint(x: frame.midX, y: frame.minY + 12 + 24 * 2))
    #expect(await live.waitUntilIdle())
    #expect(live.session.takeOutput() == "selected [10]\nselected [30]\n")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
