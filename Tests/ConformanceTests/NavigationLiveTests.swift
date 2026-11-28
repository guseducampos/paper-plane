import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private let toolbarItemAPI = -24
private let navigationContainerAPI = -19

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

private func actions(in node: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)? where !node.runsItsActionWithoutAUser: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(node)
    return found
}

private let crowdedItems = (1...12).map { "ToolbarItem(placement: .primaryAction) { Button(\"A long toolbar action number \($0)\") { print(\"item \($0)\") } }" }
    .joined(separator: "\n                ")

let crowdedBarProgram = """
import SwiftUI

struct Detail: View {
    var body: some View {
        Text("Detail")
            .navigationTitle(String(repeating: "A very long title ", count: 40))
            .toolbar {
                \(crowdedItems)
            }
    }
}

struct ContentView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            VStack {
                NavigationLink("Open") { Detail() }
            }
            .frame(width: 360)
            .navigationTitle("Root")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add") { print("added") }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { print("cancelled") }
                }
            }
        }
    }
}
"""

@MainActor
func checkCrowdedNavigationBar() async throws {
    guard case .compiled(let compiled) = compileProgram(source: crowdedBarProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let rootItems = nodes(withAPI: toolbarItemAPI, in: root).flatMap(actions)
    #expect(rootItems.count == 2)
    for item in rootItems {
        #expect(live.perform(.press(0), onControl: item), "a toolbar item could not be clicked")
        #expect(await live.waitUntilIdle())
    }
    #expect(live.perform(.press(0)))
    #expect(await live.waitUntilIdle())
    let pushed = try #require(live.model.node)
    let container = try #require(nodes(withAPI: navigationContainerAPI, in: pushed).first)
    #expect(container.int(2) == 1)
    let back = container.action(3)
    let frame = try #require(live.frame(ofControl: back, isAction: true))
    let bounds = live.contentBounds
    #expect(frame.width > 10 && frame.minX >= bounds.minX && frame.maxX <= bounds.maxX, "the back button at \(frame) left the window \(bounds)")
    let crowded = nodes(withAPI: toolbarItemAPI, in: pushed).flatMap(actions)
    #expect(crowded.count == 14)
    #expect(live.perform(.press(0), onControl: back))
    #expect(await live.waitUntilIdle())
    let popped = try #require(live.model.node)
    #expect(nodes(withAPI: navigationContainerAPI, in: popped).first?.int(2) == 0)
    #expect(live.windowTitle.isEmpty)
    #expect(!live.windowHasToolbar)
    #expect(live.session.takeOutput() == "added\ncancelled\n")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}


private let tabSelectionProgram = """
import SwiftUI

struct Counter: View {
    let name: String
    let other: String
    @Binding var selection: String
    @State private var count = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("\\(name) \\(count)")
            Button("Add to \\(name)") {
                count += 1
                print("\\(name) \\(count)")
            }
            Button("Go to \\(other)") { selection = other }
        }
        .onAppear { print("appear \\(name)") }
        .onDisappear { print("disappear \\(name)") }
    }
}

struct ContentView: View {
    @State private var selection = "first"

    var body: some View {
        TabView(selection: $selection) {
            Tab("First", systemImage: "1.circle", value: "first") {
                Counter(name: "first", other: "second", selection: $selection)
            }
            Tab("Second", systemImage: "2.circle", value: "second") {
                Counter(name: "second", other: "first", selection: $selection)
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

private let tabSelectionOutputOfSwiftc = "appear first\nfirst 1\nfirst 2\ndisappear first\nappear second\nsecond 1\ndisappear second\nappear first\nfirst 3\n"

@MainActor
func checkTabSwitchingKeepsState() async throws {
    guard case .compiled(let compiled) = compileProgram(source: tabSelectionProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    for step in [0, 0, 1, 0, 1, 0] {
        #expect(live.perform(.press(step)))
        #expect(await live.waitUntilIdle())
    }
    #expect(live.session.takeOutput() == tabSelectionOutputOfSwiftc)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let searchProgram = """
import SwiftUI

struct Countries: View {
    @State private var query = ""
    let countries = ["Brazil", "Canada", "Chile", "Denmark"]

    var filtered: [String] {
        query.isEmpty ? countries : countries.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                ForEach(filtered, id: \\.self) { country in
                    NavigationLink(country) { Text("About \\(country)") }
                }
            }
            .frame(width: 320)
            .navigationTitle("Countries")
            .searchable(text: $query, prompt: "Search countries")
            .onChange(of: query) { _, newValue in
                print("\\(newValue): \\(filtered.count)")
            }
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Countries", systemImage: "globe") {
                Countries()
            }
            Tab("Other", systemImage: "star") {
                Text("Other")
            }
        }
    }
}
"""

private let searchableAPI = -25

@MainActor
func checkSearchFieldFilters() async throws {
    guard case .compiled(let compiled) = compileProgram(source: searchProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let search = try #require(nodes(withAPI: searchableAPI, in: root).first)
    guard case .stringBinding(let id, _)? = search.argumentValue(1) else {
        Issue.record("the search node holds no text binding")
        return
    }
    #expect(live.perform(.type(0, text: "ch"), onControl: id), "the search field could not be typed into")
    #expect(await live.waitUntilIdle())
    let filtered = try #require(live.model.node)
    #expect(nodes(withAPI: -22, in: filtered).count == 1)
    #expect(live.perform(.press(0)))
    #expect(await live.waitUntilIdle())
    let pushed = try #require(live.model.node)
    #expect(nodes(withAPI: navigationContainerAPI, in: pushed).first?.int(2) == 1)
    #expect(live.windowTitle.isEmpty)
    #expect(!live.windowHasToolbar)
    let output = live.session.takeOutput()
    #expect(output.hasSuffix("ch: 1\n"), "the search printed \(output)")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
