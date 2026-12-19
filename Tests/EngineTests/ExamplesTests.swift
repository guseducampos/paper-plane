import Engine
import EngineVM
import Foundation
import Testing

private let examplesFolder = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Examples")

private let exampleFiles: [URL] = ((try? FileManager.default.contentsOfDirectory(at: examplesFolder, includingPropertiesForKeys: nil)) ?? [])
    .filter { $0.pathExtension == "swift" }
    .sorted { $0.path < $1.path }

private let fetchingExamples: [String: String] = [
    "hacker-news.swift": "Couldn't load stories",
    "weather.swift": "allow api.open-meteo.com",
    "repo-browser.swift": "Search Failed",
]

private func compiledExample(_ url: URL) -> CompiledProgram? {
    guard let source = try? String(contentsOf: url, encoding: .utf8) else { return nil }
    switch compileProgram(source: source) {
    case .compiled(let compiled): return compiled
    case .rejected(let diagnostics):
        Issue.record("\(url.lastPathComponent) was rejected: \(diagnostics)")
        return nil
    }
}

private func shownStrings(in root: ViewNode) -> [String] {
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

@Test func thereAreElevenExamples() {
    #expect(exampleFiles.count == 11)
}

@Test func exampleGuideLinksEveryProgramOnBothPlatforms() throws {
    let guide = try String(contentsOf: examplesFolder.appending(path: "Examples.md"), encoding: .utf8)
    for program in exampleFiles {
        let name = program.lastPathComponent
        for target in [name, "ios/" + name] {
            let linked = guide.contains("](\(target))")
            #expect(linked, "Missing source link for \(target)")
        }
    }
}

@Test(arguments: exampleFiles)
func everyExampleValidatesAndRenders(_ url: URL) throws {
    let compiled = try #require(compiledExample(url))
    let result = evaluateRootView(compiled)
    guard case .rendered = result.outcome else {
        Issue.record("\(url.lastPathComponent) did not render: \(result.outcome)")
        return
    }
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct ExampleSessionTests {
    @Test(arguments: fetchingExamples.keys.sorted())
    func aFetchingExampleShowsAnErrorWhenItsHostIsNotAllowed(_ name: String) async throws {
        let compiled = try #require(compiledExample(examplesFolder.appending(path: name)))
        let session = ProgramSession(compiled)
        guard case .rendered(let first) = session.outcome else {
            Issue.record("\(name) did not render")
            return
        }
        for (token, action) in actions(withAPI: -42, in: first).enumerated() {
            _ = await session.handle([.startTask(action: action, token: token + 1)])
        }
        let deadline = ContinuousClock.now + .seconds(10)
        while ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
            if case .rendered(let node) = session.outcome, session.liveTaskCount == 0,
               shownStrings(in: node).contains(where: { $0.contains(fetchingExamples[name] ?? "") }) {
                break
            }
        }
        guard case .rendered(let node) = session.outcome else {
            Issue.record("\(name) stopped: \(session.outcome)")
            return
        }
        let expected = fetchingExamples[name] ?? ""
        #expect(shownStrings(in: node).contains { $0.contains(expected) }, "\(shownStrings(in: node))")
        #expect(session.networkRefusals.allSatisfy { $0.reason == .noNetworkGranted })
        #expect(!session.networkRefusals.isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
