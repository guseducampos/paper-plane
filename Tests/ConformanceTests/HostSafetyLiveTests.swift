import Engine
import EngineHarness
import Foundation
import EngineBytecode
import EngineSwiftUI
import Testing

private let selectableLinkProgram = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Read [the docs](https://example.com) now and more words here")
            .textSelection(.enabled)
            .padding()
    }
}
"""

@MainActor
func checkSelectableTextOffersNoLinkItems() async throws {
    guard case .compiled(let compiled) = compileProgram(source: selectableLinkProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let bounds = live.contentBounds
    var menus: [[String]] = []
    for x in stride(from: bounds.minX + 5, to: bounds.maxX, by: 10) {
        menus.append(live.contextMenuTitles(at: CGPoint(x: x, y: bounds.midY)))
    }
    #expect(menus.contains { $0.contains("Copy") }, "no context menu reached the selectable text: \(menus)")
    let linkItems = menus.flatMap { $0 }.filter { $0.localizedCaseInsensitiveContains("link") || $0.localizedCaseInsensitiveContains("open") }
    #expect(linkItems.isEmpty, "selectable text offers \(linkItems)")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func groupedFormProgram(rows: Int, container: String = "Form", style: String = ".formStyle(.grouped)") -> String {
    """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(container) {
                ForEach(0..<\(rows), id: \\.self) { row in
                    Text("row \\(row)")
                }
            }
            \(style)
        }
    }
    """
}

@MainActor
func checkGroupedFormsStayWithinTheStallCap() async throws {
    let start = ContinuousClock.now
    guard case .compiled(let largest) = compileProgram(source: groupedFormProgram(rows: maximumFormRows)),
          let live = LiveProgram(largest, hostFrame: CGSize(width: 400, height: 600)) else {
        Issue.record("engine did not draw a grouped form of \(maximumFormRows) rows")
        return
    }
    #expect(await live.waitUntilIdle())
    #expect(start.duration(to: .now) < .seconds(2), "a grouped form of \(maximumFormRows) rows took \(start.duration(to: .now)) to draw")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    for rows in [maximumFormRows + 1, 5000] {
        guard case .compiled(let compiled) = compileProgram(source: groupedFormProgram(rows: rows)) else {
            Issue.record("engine rejected a grouped form of \(rows) rows")
            continue
        }
        let session = ProgramSession(compiled)
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected a grouped form of \(rows) rows to stop, got \(session.outcome)")
            continue
        }
        #expect(trap.reason == TrapReason.formTooLarge.message)
        _ = session.close()
    }
}
