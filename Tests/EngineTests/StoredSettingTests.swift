import Engine
import EngineVM
import Testing

private let program = """
import SwiftUI

struct ContentView: View {
    @AppStorage("name") private var name = "Ada"
    @AppStorage("count") private var count = 0
    var body: some View {
        VStack {
            Button("Grow") { name += "!"; count += 1 }
            Text(name)
        }
    }
}
"""

private func settingsSession(_ store: any ProgramSettingsStore) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: program) else { return nil }
    return ProgramSession(compiled, settings: store)
}

private func strings(in node: ViewNode) -> [String] {
    node.arguments.flatMap { argument -> [String] in
        switch argument {
        case .string(let value)?: [value]
        case .view(let child)?: strings(in: child)
        case .views(let children)?: children.flatMap(strings)
        default: []
        }
    }
}

extension OneAtATimeOnTheMainActor {
    @MainActor @Suite(.serialized) struct StoredSettingTests {
        @Test func aStoreKeepsWrittenValuesForTheNextSessionAndNeverTheDefaults() async throws {
            let store = InMemorySettingsStore()
            let first = try #require(settingsSession(store))
            #expect(store.settings.isEmpty)
            guard case .rendered(let root) = first.outcome, let action = buttonAction(in: root) else {
                Issue.record("no button")
                return
            }
            _ = await first.handle([.action(action)])
            #expect(store.settings["name"] == .string("Ada!"))
            #expect(store.settings["count"] == .int(1))
            first.close()
            let second = try #require(settingsSession(store))
            guard case .rendered(let reopened) = second.outcome else {
                Issue.record("no view")
                return
            }
            #expect(strings(in: reopened).contains("Ada!"))
            second.close()
        }

        @Test func aStoredValueOfAnotherTypeFallsBackToTheDefault() throws {
            let store = InMemorySettingsStore(["name": .int(3), "count": .string("x")])
            let session = try #require(settingsSession(store))
            guard case .rendered(let root) = session.outcome else {
                Issue.record("no view")
                return
            }
            #expect(strings(in: root).contains("Ada"))
            session.close()
        }

        @Test func aStringPastTheCapIsNotStoredAndIsReported() async throws {
            let store = InMemorySettingsStore(["name": .string(String(repeating: "a", count: maximumStoredSettingBytes))])
            let session = try #require(settingsSession(store))
            guard case .rendered(let root) = session.outcome, let action = buttonAction(in: root) else {
                Issue.record("no button")
                return
            }
            _ = await session.handle([.action(action)])
            #expect(session.settingsFailures == [.valueTooLarge(key: "name", bytes: maximumStoredSettingBytes + 1)])
            #expect(store.settings["count"] == .int(1))
            #expect(store.settings["name"] == .string(String(repeating: "a", count: maximumStoredSettingBytes)))
            session.close()
        }

        @Test func aSettingBoxThatTripsTheMemoryLimitIsReleased() throws {
            guard case .compiled(let compiled) = compileProgram(source: program) else {
                Issue.record("rejected")
                return
            }
            let store = InMemorySettingsStore(["name": .string(String(repeating: "a", count: 200_000))])
            let session = ProgramSession(compiled, limits: ResourceLimits(maximumHeapBytes: 100_000), settings: store)
            guard case .trapped(let trap) = session.outcome else {
                Issue.record("expected the memory limit, got \(session.outcome)")
                return
            }
            #expect(trap.cause == .memoryLimitExceeded)
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func oversizedValuesAreReportedOncePerKeyWhateverTheNumberOfBatches() async throws {
            let source = """
            import SwiftUI

            struct ContentView: View {
                @AppStorage("first") private var first = ""
                @AppStorage("second") private var second = ""
                @AppStorage("count") private var count = 0
                var body: some View {
                    Button("Tap \\(count)") {
                        if first.isEmpty { first = String(repeating: "a", count: 9000); second = String(repeating: "b", count: 9000) }
                        count += 1
                    }
                }
            }
            """
            guard case .compiled(let compiled) = compileProgram(source: source) else {
                Issue.record("rejected")
                return
            }
            let session = ProgramSession(compiled, settings: InMemorySettingsStore())
            for _ in 0..<6 {
                guard case .rendered(let root) = session.outcome, let action = buttonAction(in: root) else {
                    Issue.record("no button")
                    return
                }
                _ = await session.handle([.action(action)])
            }
            #expect(session.settingsFailures.count == 2, "\(session.settingsFailures)")
            session.close()
        }
    }
}

@Test func aCurrencyCodeOtherThanThreeCapitalLettersStopsTheProgram() {
    let result = runProgram(source: """
    import SwiftUI

    let code = "usd"
    print("before")
    print(3.5.formatted(.currency(code: code)))
    """)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.cause == .invalidCurrencyCode)
    #expect(trap.line == 5)
    #expect(result.output == "before\n")
}
