import Engine
import EngineHarness
import Foundation
import Testing
import ViewSnapshot

private let statefulPackageComponents = """
import SwiftUI
import DesignKit

struct ContentView: View {
    @State private var enabled = false
    @State private var renames = 0

    var body: some View {
        VStack {
            DKCounter()
            DKCounter()
            DKToggleRow("Enabled \\(renames)", isOn: $enabled)
            Button("Rename") { renames += 1 }
        }
        .onChange(of: enabled) { _, newValue in
            print("enabled", newValue)
        }
    }
}
"""

extension LiveWindowTests {
    @MainActor
    @Test("A package's stateful components keep their own state per placement and write the bindings they receive")
    func packageStatefulComponentsKeepTheirState() async throws {
        guard case .compiled(let compiled) = try PackageFixtures.compile(source: statefulPackageComponents), let live = LiveProgram(compiled) else {
            Issue.record("engine did not produce a view: \(try PackageFixtures.run(source: statefulPackageComponents).outcome.summary)")
            return
        }
        let steps: [InteractionStep] = [.press(0), .press(0), .press(1), .press(2), .toggle(0, to: true), .press(0)]
        for step in steps {
            #expect(live.perform(step), "step \(step) found no control")
            #expect(await live.waitUntilIdle())
        }
        #expect(live.session.takeOutput() == "count 1\ncount 2\ncount 1\nenabled true\ncount 3\n")
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
