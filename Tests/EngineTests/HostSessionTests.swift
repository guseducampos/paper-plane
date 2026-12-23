@testable import Capabilities
@testable import Engine
import EngineVM
import Foundation
import Testing

@MainActor
final class HostedProgram {
    let session: ProgramSession
    let clock = ManualClock()
    private var pending: [ProgramEvent] = []
    private var nextToken = 0

    convenience init?(_ source: String, _ capabilities: CapabilityAccess = .none) {
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("the program did not compile: \(compileProgram(source: source))")
            return nil
        }
        self.init(compiled, capabilities)
    }

    init(_ compiled: CompiledProgram, _ capabilities: CapabilityAccess) {
        session = ProgramSession(compiled, capabilities: capabilities)
        session.clock = clock
        session.taskReady = { [weak self] in self?.pending.append($0) }
    }

    var texts: [String] {
        guard case .rendered(let tree) = session.outcome else { return [] }
        return strings(in: tree)
    }

    var waitingForUpdates: Int { session.hostDataFlights.count }

    func startTasks() async {
        guard case .rendered(let tree) = session.outcome else { return }
        for action in actions(in: tree, ofTasks: true) {
            nextToken += 1
            _ = await session.handle([.startTask(action: action, token: nextToken)])
        }
    }

    func tap(_ index: Int = 0) async {
        guard case .rendered(let tree) = session.outcome else { return }
        let buttons = actions(in: tree, ofTasks: false)
        guard buttons.indices.contains(index) else {
            Issue.record("no button \(index)")
            return
        }
        _ = await session.handle([.action(buttons[index])])
    }

    func settle(advancing step: Duration = .zero, until isDone: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(10)
        while !isDone(), ContinuousClock.now < deadline {
            clock.advance(by: step)
            let batch = pending
            pending = []
            if !batch.isEmpty { _ = await session.handle(batch) }
            try? await Task.sleep(for: .milliseconds(2))
        }
        #expect(isDone(), "the program did not reach the expected state: \(texts)")
    }

    private func strings(in node: ViewNode) -> [String] {
        node.arguments.flatMap { argument -> [String] in
            switch argument {
            case .string(let text)?: [text]
            case .view(let child)?: strings(in: child)
            case .views(let children)?: children.flatMap(strings)
            default: []
            }
        }
    }

    private func actions(in node: ViewNode, ofTasks: Bool) -> [Int] {
        let isTask = node.api == -42
        return node.arguments.flatMap { argument -> [Int] in
            switch argument {
            case .action(let action)? where isTask == ofTasks: [action]
            case .view(let child)?: actions(in: child, ofTasks: ofTasks)
            case .views(let children)?: children.flatMap { actions(in: $0, ofTasks: ofTasks) }
            default: []
            }
        }
    }
}

private final class PromptingHost: HostProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var prompts: [(call: HostCall, answer: CheckedContinuation<Bool, Never>)] = []
    private var storedCalls: [HostCall] = []
    private var storedPromptCount = 0
    let answersCalls: Bool

    init(answersCalls: Bool = true) {
        self.answersCalls = answersCalls
    }

    var promptCount: Int { lock.withLock { storedPromptCount } }
    var calls: [HostCall] { lock.withLock { storedCalls } }

    func perform(_ action: HostAction) async throws {}

    func approve(_ call: HostCall) async -> Bool {
        await withCheckedContinuation { answer in
            lock.withLock {
                storedPromptCount += 1
                prompts.append((call, answer))
            }
        }
    }

    func decide(_ approved: Bool) {
        let waiting = lock.withLock { () -> [(call: HostCall, answer: CheckedContinuation<Bool, Never>)] in
            defer { prompts = [] }
            return prompts
        }
        waiting.forEach { $0.answer.resume(returning: approved) }
    }

    func respond(to call: HostCall) async throws -> Data {
        lock.withLock { storedCalls.append(call) }
        guard answersCalls else {
            try await Task.sleep(for: .seconds(3_600))
            return Data()
        }
        return Data("\"QX7\"".utf8)
    }
}

private let bookingProgram = """
import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var status = "idle"
    @State private var work: Task<Void, Never>?

    var body: some View {
        VStack {
            Text(status)
            Button("Book") {
                work = Task { await book() }
            }
            Button("Stop") {
                work?.cancel()
            }
        }
    }

    func book() async {
        status = "asking"
        do {
            let reply = try await Host.call("book", payload: Data("{}".utf8))
            status = "booked " + (String(data: reply, encoding: .utf8) ?? "")
        } catch HostFailure.denied {
            status = "declined"
        } catch HostFailure.unavailable {
            status = "unavailable"
        } catch {
            status = "cancelled"
        }
    }
}
"""

private let feedProgram = """
import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var history: [String] = []

    var body: some View {
        Text(history.joined(separator: ","))
            .task {
                do {
                    history.append(try await HostData.text("status"))
                    while true {
                        let update = try await HostData.next("status")
                        history.append(String(data: update, encoding: .utf8) ?? "")
                    }
                } catch {
                    history.append("ended")
                }
            }
    }
}
"""

extension OneAtATimeOnTheMainActor {
    @MainActor
    @Suite struct HostSessions {
        @Test func aCardWaitsForTheUserThenShowsTheReply() async throws {
            let host = PromptingHost()
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            program.clock.advance(by: .seconds(600))
            await program.settle { program.texts.contains("asking") }
            #expect(host.calls.isEmpty)
            host.decide(true)
            await program.settle { program.texts.contains("booked \"QX7\"") }
            #expect(host.calls.count == 1)
            #expect(await program.session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aDeclinedCallNeverRuns() async throws {
            let host = PromptingHost()
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            host.decide(false)
            await program.settle { program.texts.contains("declined") }
            #expect(host.calls.isEmpty)
            #expect(program.session.capabilityRefusals.map(\.reason) == [.declined])
            _ = program.session.close()
        }

        @Test func aCallCancelledDuringTheApprovalNeverRuns() async throws {
            let host = PromptingHost()
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            await program.tap(1)
            await program.settle { program.texts.contains("cancelled") }
            host.decide(true)
            try await Task.sleep(for: .milliseconds(50))
            #expect(host.calls.isEmpty)
            _ = program.session.close()
        }

        @Test func aSessionClosedDuringTheApprovalNeverRuns() async throws {
            let host = PromptingHost()
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            _ = program.session.close()
            host.decide(true)
            try await Task.sleep(for: .milliseconds(50))
            #expect(host.calls.isEmpty)
        }

        @Test func onlyOneApprovalIsShownAtATime() async throws {
            let host = PromptingHost()
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            await program.tap()
            await program.settle { program.session.capabilityRefusals.map(\.reason) == [.tooManyInFlight] }
            #expect(host.promptCount == 1)
            host.decide(false)
            _ = program.session.close()
        }

        @Test func aToolThatNeverAnswersTimesOutAfterTheApproval() async throws {
            let host = PromptingHost(answersCalls: false)
            let program = try #require(HostedProgram(bookingProgram, CapabilityAccess(host: .granted(host))))
            await program.tap()
            await program.settle { host.promptCount == 1 }
            host.decide(true)
            await program.settle { host.calls.count == 1 }
            #expect(program.texts.contains("asking"))
            await program.settle(advancing: .seconds(30)) { program.texts.contains("unavailable") }
            #expect(program.clock.now >= HostLimits().callTimeout)
            _ = program.session.close()
        }

        @Test func aCardFollowsTheHostsUpdates() async throws {
            let feed = HostDataFeed(strings: ["status": "a"])
            let program = try #require(HostedProgram(feedProgram, CapabilityAccess(hostData: .granted(feed))))
            await program.startTasks()
            await program.settle(advancing: .milliseconds(20)) { program.texts.contains("a") }
            feed.update("status", to: Data("b".utf8))
            await program.settle(advancing: .milliseconds(20)) { program.texts.contains("a,b") }
            feed.update("status", to: Data("b".utf8))
            feed.update("other", to: Data("x".utf8))
            feed.update("status", to: Data("c".utf8))
            await program.settle(advancing: .milliseconds(20)) { program.texts.contains("a,b,c") }
            #expect(await program.session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aBurstOfUpdatesDeliversOnlyTheNewest() async throws {
            let feed = HostDataFeed(strings: ["status": "a"])
            let program = try #require(HostedProgram(feedProgram, CapabilityAccess(hostData: .granted(feed))))
            await program.startTasks()
            await program.settle { program.texts.contains("a") }
            feed.update("status", to: Data("b".utf8))
            await program.settle { program.texts.contains("a,b") }
            for value in 0..<500 {
                feed.update("status", to: Data("\(value)".utf8))
            }
            await program.settle(advancing: .milliseconds(20)) { program.texts.contains { $0.hasSuffix(",499") } }
            #expect(program.texts == ["a,b,499"])
            _ = program.session.close()
        }

        @Test func aProviderWithoutUpdatesEndsTheWait() async throws {
            struct ReadOnly: HostDataProvider {
                func readData(forKey key: String) async throws -> Data { Data("a".utf8) }
            }
            let program = try #require(HostedProgram(feedProgram, CapabilityAccess(hostData: .granted(ReadOnly()))))
            await program.startTasks()
            await program.settle { program.texts.contains("a,ended") }
            _ = program.session.close()
        }

        @Test func focusStateAfterSixtyFourStatesKeepsItsOwnStorage() async throws {
            let states = (0..<64).map { "    @State private var s\($0) = \"value \($0)\"" }.joined(separator: "\n")
            let program = try #require(HostedProgram("""
            import SwiftUI

            struct ContentView: View {
            \(states)
                @FocusState private var isFocused: Bool

                var body: some View {
                    VStack {
                        TextField("Name", text: $s0).focused($isFocused)
                        Text(isFocused ? "focused" : "resting")
                        Text(s0)
                        Button("Focus") { isFocused = true; s1 = "changed" }
                    }
                }
            }
            """))
            await program.tap(2)
            #expect(program.texts.contains("focused"))
            #expect(program.texts.contains("value 0"))
            #expect(program.session.stateSnapshot().views.first?.state["s1"] == .string("changed"))
            #expect(await program.session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aViewWithNothingToDescribeIsLeftOutOfTheSnapshot() async throws {
            let states = (0..<66).map { "    @FocusState private var f\($0): Bool" }.joined(separator: "\n")
            let program = try #require(HostedProgram("""
            import SwiftUI

            struct ContentView: View {
            \(states)
                @State private var name = ""

                var body: some View { VStack { TextField("Name", text: $name).focused($f65); Plain() } }
            }

            struct Plain: View {
            \(states)

                var body: some View { Text(f65 ? "focused" : "resting") }
            }
            """))
            #expect(program.session.stateSnapshot().views.map(\.view) == ["ContentView"])
            _ = program.session.close()
        }

        @Test func waitsCancelledOldestFirstDoNotDelayTheNextUpdate() async throws {
            let feed = HostDataFeed(strings: ["status": "0"])
            let program = try #require(HostedProgram("""
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                @State private var seen = ""
                @State private var works: [Task<Void, Never>] = []

                var body: some View {
                    VStack {
                        Text(seen)
                        Button("Follow") { works.append(Task { await follow() }) }
                        Button("Stop") { if !works.isEmpty { works.removeFirst().cancel() } }
                    }
                }

                func follow() async {
                    guard let update = try? await HostData.next("status") else { return }
                    seen = String(decoding: update, as: UTF8.self)
                }
            }
            """, CapabilityAccess(hostData: .granted(feed))))
            await program.tap()
            await program.settle { program.texts.contains("0") }
            for _ in 0..<8 { await program.tap() }
            await program.settle { program.waitingForUpdates == 8 }
            for _ in 0..<9 { await program.tap(1) }
            await program.settle { program.waitingForUpdates == 0 }
            await program.tap()
            await program.settle { program.waitingForUpdates == 1 }
            feed.update("status", to: Data("1".utf8))
            program.clock.advance(by: HostDataLimits().minimumUpdateInterval)
            await program.settle { program.texts.contains("1") }
            _ = program.session.close()
        }

        @Test func cancelledWaitsDoNotDelayTheNextUpdate() async throws {
            let feed = HostDataFeed(strings: ["status": "0"])
            let program = try #require(HostedProgram("""
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                @State private var seen = ""
                @State private var work: Task<Void, Never>?

                var body: some View {
                    VStack {
                        Text(seen)
                        Button("Follow") {
                            work?.cancel()
                            work = Task { await follow() }
                        }
                    }
                }

                func follow() async {
                    guard let update = try? await HostData.next("status") else { return }
                    seen = String(decoding: update, as: UTF8.self)
                }
            }
            """, CapabilityAccess(hostData: .granted(feed))))
            await program.tap()
            await program.settle { program.texts.contains("0") }
            for _ in 0..<30 {
                let earlier = program.session.hostDataFlights.values.first?.request.id
                await program.tap()
                await program.settle { program.waitingForUpdates == 1 && program.session.hostDataFlights.values.first?.request.id != earlier }
            }
            feed.update("status", to: Data("1".utf8))
            program.clock.advance(by: .milliseconds(200))
            await program.settle { program.texts.contains("1") }
            _ = program.session.close()
        }

        @Test func everyKeyIsFollowedHoweverManyAProgramReads() async throws {
            let feed = HostDataFeed(strings: Dictionary(uniqueKeysWithValues: (0..<70).map { ("k\($0)", "v") }))
            var limits = HostDataLimits()
            limits.maximumRequestsPerMinute = 200
            let program = try #require(HostedProgram("""
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                @State private var seen = "none"

                var body: some View {
                    Text(seen).task {
                        for index in 0..<70 { _ = try? await HostData.text("k\\(index)") }
                        seen = "waiting"
                        guard let update = try? await HostData.next("k69") else { return }
                        seen = String(decoding: update, as: UTF8.self)
                    }
                }
            }
            """, CapabilityAccess(hostData: .granted(feed, limits: limits))))
            await program.startTasks()
            await program.settle { program.texts.contains("waiting") }
            try await Task.sleep(for: .milliseconds(50))
            #expect(program.texts.contains("waiting"))
            feed.update("k69", to: Data("new".utf8))
            await program.settle { program.texts.contains("new") }
            _ = program.session.close()
        }

        @Test func theStateOfACardReadsAsJSON() async throws {
            let program = try #require(HostedProgram("""
            import SwiftUI

            enum Cabin { case economy, business }
            enum Payment { case cash; case card(last4: String) }

            struct Passenger: Identifiable {
                let id: Int
                var name: String
                var seat: String?
            }

            @Observable
            final class Cart {
                var total = 380.5
                var items = ["fare"]
            }

            struct Counter: View {
                let label: String
                @State private var count = 1

                var body: some View {
                    Button(label) { count += 1 }
                }
            }

            struct ContentView: View {
                @State private var cabin = Cabin.business
                @State private var payment = Payment.card(last4: "4242")
                @State private var passengers = [Passenger(id: 1, name: "Ada", seat: "12A"), Passenger(id: 2, name: "Lin", seat: nil)]
                @State private var prices = ["fare": 380, "bag": 40]
                @State private var cart = Cart()
                @State private var departure = Date(timeIntervalSince1970: 1_700_000_000)
                @State private var tint = Color.red
                @State private var ratio = 0.0

                var body: some View {
                    VStack {
                        Text(passengers[0].name).foregroundStyle(tint)
                        Counter(label: "First")
                        Counter(label: "Second")
                        Button("Divide") { ratio = 1 / ratio }
                    }
                }
            }
            """))
            await program.tap(1)
            await program.tap(2)
            let snapshot = program.session.stateSnapshot()
            #expect(snapshot.views.map(\.view) == ["ContentView", "Counter", "Counter"])
            #expect(snapshot.omitted == ["ContentView.tint"])
            #expect(!snapshot.isTruncated)
            let expected = try JSONValue(parsing: """
            {
              "cabin": "business", "payment": {"card": {"last4": "4242"}},
              "passengers": [{"id": 1, "name": "Ada", "seat": "12A"}, {"id": 2, "name": "Lin", "seat": null}],
              "prices": {"fare": 380, "bag": 40}, "cart": {"total": 380.5, "items": ["fare"]},
              "departure": "2023-11-14T22:13:20Z", "ratio": null
            }
            """)
            #expect(JSONValue.object(snapshot.views[0].state) == expected)
            #expect(snapshot.views[1].state == ["count": .integer(1)])
            #expect(snapshot.views[2].state == ["count": .integer(2)])
            _ = program.session.close()
            #expect(program.session.stateSnapshot() == StateSnapshot())
        }

        @Test func aStateThatRefersToItselfOrIsHugeIsCutShort() throws {
            let program = try #require(HostedProgram("""
            import SwiftUI

            @Observable
            final class Node {
                var next: Node?
                var name = "node"
            }

            func makeCycle() -> Node {
                let node = Node()
                node.next = node
                return node
            }

            struct ContentView: View {
                @State private var node = makeCycle()
                @State private var many = Array(repeating: 7, count: 100_000)
                @State private var text = String(repeating: "x", count: 1_000_000)
                var body: some View { Text(node.name) }
            }
            """))
            let started = ContinuousClock.now
            let snapshot = program.session.stateSnapshot()
            #expect(ContinuousClock.now - started < .milliseconds(200))
            #expect(snapshot.isTruncated)
            #expect(snapshot.json.data().count < 600_000)
            _ = program.session.close()
        }
    }
}

private enum FixtureReading: Equatable {
    case denied, unavailable, pending, allow, values([String: [String]]), malformed
}

@Test(arguments: [
    "denied", "unavailable", "pending", "{}", #"{"a": "1"}"#, #"{"a": ["1", "2"], "b": "x"}"#, #"{"a": ["1", "1"]}"#, #"{"a": []}"#,
    #"{"a": 1}"#, "[]", "", "Denied", "allow", "{",
])
func theDataStubAndTheEngineReadEveryFixtureTheSameWay(_ fixture: String) {
    let stub: FixtureReading = switch HostDataFixture.parse(fixture) {
    case .denied?: .denied
    case .unavailable?: .unavailable
    case .pending?: .pending
    case .values(let values)?: .values(values)
    case nil: .malformed
    }
    let engine: FixtureReading = switch FixedHostDataProvider(fixture: fixture)?.answer {
    case .failure(.denied)?: .denied
    case .failure(.unavailable)?: .unavailable
    case .never?: .pending
    case .values(let values)?: .values(values.mapValues { $0.map { String(decoding: $0, as: UTF8.self) } })
    case nil: .malformed
    }
    #expect(stub == engine)
}

@Test(arguments: ["denied", "unavailable", "pending", "allow", "{}", #"{"a": "1"}"#, #"{"a": ["1"]}"#, "[]", "", "Allow", "{"])
func theHostStubAndTheEngineReadEveryFixtureTheSameWay(_ fixture: String) {
    let stub: FixtureReading = switch HostFixture.parse(fixture) {
    case .denied?: .denied
    case .unavailable?: .unavailable
    case .pending?: .pending
    case .allow?: .allow
    case .replies(let replies)?: .values(replies.mapValues { [$0] })
    case nil: .malformed
    }
    let engine: FixtureReading = switch FixedHostProvider(fixture: fixture)?.answer {
    case .failure(.denied)?: .denied
    case .failure(.unavailable)?: .unavailable
    case .never?: .pending
    case .allow?: .allow
    case .replies(let replies)?: .values(replies.mapValues { [String(decoding: $0, as: UTF8.self)] })
    case nil: .malformed
    }
    #expect(stub == engine)
}
