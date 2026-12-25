import Engine
import EngineHarness
import EngineVM
import Foundation
import PaperPlaneAgent
@testable import PaperPlaneShowcase
import SwiftUI
import Testing
import ViewSnapshot

private let paymentManifest = """
{
  "data": {"status": {"type": "string"}},
  "actions": {
    "pay": {"description": "Pays", "input": {}, "output": {}},
    "history": {"input": {}, "output": {}, "requiresApproval": false}
  }
}
"""

private func paymentCard(_ payload: String = #"Data("{\"amount\": 5}".utf8)"#) -> String {
    """
    import SwiftUI
    import Capabilities

    struct ContentView: View {
        @State private var status = "idle"
        @State private var update = "none"
        @State private var payment: Task<Void, Never>?
        @State private var watches: [Task<Void, Never>] = []

        var body: some View {
            VStack {
                Text(status)
                Text(update)
                Button("Pay") { payment = Task { await call("pay") } }
                Button("Stop") { payment?.cancel() }
                Button("History") { payment = Task { await call("history") } }
                Button("Watch") { watches.append(Task { await watch() }) }
                Button("Unwatch") { if !watches.isEmpty { watches.removeFirst().cancel() } }
            }
        }

        func call(_ name: String) async {
            status = "asking"
            do {
                let reply = try await Host.call(name, payload: \(payload))
                status = "reply " + String(decoding: reply, as: UTF8.self)
            } catch HostFailure.denied {
                status = "declined"
            } catch HostFailure.unavailable {
                status = "unavailable"
            } catch {
                status = "stopped"
            }
        }

        func watch() async {
            guard let next = try? await HostData.next("status") else { return }
            update = String(decoding: next, as: UTF8.self)
        }
    }

    """
}

private enum PaymentControl: Int {
    case pay, stop, history, watch, unwatch
}

private final class PaymentHost: @unchecked Sendable {
    private let lock = NSLock()
    private var waiting: [CheckedContinuation<Bool, Never>] = []
    private var storedApprovals: [HostCall] = []
    private var storedCalls: [HostCall] = []

    var approvals: [HostCall] { lock.withLock { storedApprovals } }
    var calls: [HostCall] { lock.withLock { storedCalls } }

    func approve(_ call: HostCall) async -> Bool {
        await withCheckedContinuation { answer in
            lock.withLock {
                storedApprovals.append(call)
                waiting.append(answer)
            }
        }
    }

    func decide(_ approved: Bool) {
        lock.withLock {
            defer { waiting = [] }
            return waiting
        }.forEach { $0.resume(returning: approved) }
    }

    func perform(_ call: HostCall, answering reply: JSONValue) -> JSONValue {
        lock.withLock { storedCalls.append(call) }
        return reply
    }
}

@MainActor
private final class AgentStage {
    let host = PaymentHost()
    let toolbox: AgentToolbox
    let model: ScriptedAgentModel
    let conversation: AgentConversation
    private var dataLimits = HostDataLimits()
    private(set) var card: LiveProgram?
    private(set) var text = ""
    private(set) var repairs: [[Diagnostic]] = []

    init(_ replies: [String], toolReply: JSONValue = .string("paid"), pause: Duration = .zero, updateInterval: Duration = .milliseconds(100)) throws {
        dataLimits.minimumUpdateInterval = updateInterval
        let host = host
        toolbox = try AgentToolbox(
            manifest: try HostManifest(json: paymentManifest),
            data: HostDataFeed(strings: ["status": #""ready""#]),
            tools: ["pay": { host.perform($0, answering: toolReply) }, "history": { host.perform($0, answering: toolReply) }],
            approve: { await host.approve($0) }
        )
        model = ScriptedAgentModel(replies: replies, pause: pause)
        conversation = AgentConversation(model: model, toolbox: toolbox)
    }

    func ask(_ question: String) async throws {
        let report = card.map { CardReport(state: $0.session.stateSnapshot()) }
        for try await update in conversation.send(question, card: report) {
            switch update {
            case .text(let piece): text += piece
            case .card(let card) where card.isComplete: await show(card.program)
            case .card: break
            case .repairing(_, let problems): repairs.append(problems)
            case .cardFailed(let problems): Issue.record("the card never compiled: \(problems)")
            }
        }
    }

    func click(_ control: PaymentControl) {
        #expect(card?.perform(.press(control.rawValue)) == true, "\(control) is not on screen")
    }

    func wait(for expected: String, seconds: Int = 10) async {
        await wait(expected, seconds: seconds) { shown.contains(expected) }
    }

    func wait(_ what: String, seconds: Int = 10, until isDone: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(seconds)
        while !isDone(), ContinuousClock.now < deadline { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(isDone(), "waited for \(what), but the card shows \(shown)")
    }

    var shown: [String] {
        card?.controlTree.map(texts) ?? []
    }

    func close() async {
        host.decide(false)
        guard let card else { return }
        #expect(await card.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
        self.card = nil
    }

    private func show(_ program: CompiledProgram) async {
        await close()
        card = LiveProgram(program, capabilities: toolbox.capabilities(dataLimits: dataLimits))
    }

    private func texts(in node: ViewNode) -> [String] {
        node.arguments.flatMap { argument -> [String] in
            switch argument {
            case .string(let text)?: [text]
            case .view(let child)?: texts(in: child)
            case .views(let children)?: children.flatMap(texts)
            default: []
            }
        }
    }
}

private func fenced(_ source: String) -> String { "```swift card\n\(source)```" }

@MainActor
private func clickApprove(on panel: LiveSnapshot) {
    panel.click(at: CGPoint(x: panel.contentBounds.maxX - 50, y: panel.contentBounds.maxY - 28))
}

@MainActor
private func clickApprove(on panel: LiveSnapshot, until isDecided: () -> Bool) async {
    let deadline = ContinuousClock.now + .seconds(10)
    while !isDecided(), ContinuousClock.now < deadline {
        clickApprove(on: panel)
        try? await Task.sleep(for: .milliseconds(20))
    }
}

extension OneAtATimeOnTheMainActor {
    @MainActor
    @Suite struct AgentEndToEnd {
        @Test func aClickedCardAsksRunsTheToolAndTellsTheModel() async throws {
            let stage = try AgentStage(["Pay here:\n" + fenced(paymentCard()), "You paid."])
            try await stage.ask("let me pay")
            #expect(stage.repairs.isEmpty)
            stage.click(.pay)
            await stage.wait("the approval") { stage.host.approvals.count == 1 }
            #expect(stage.host.approvals.first?.input == .object(["amount": .integer(5)]))
            #expect(stage.host.calls.isEmpty)
            stage.host.decide(true)
            await stage.wait(for: #"reply "paid""#)
            #expect(stage.host.calls == stage.host.approvals)
            try await stage.ask("did it work?")
            #expect(stage.text == "Pay here:\nYou paid.")
            #expect(stage.model.requests.last?.messages.last?.text.contains(#""status":"reply \"paid\"""#) == true)
            await stage.close()
        }

        @Test func aPayloadInAnotherEncodingNeverReachesTheApprovalOrTheTool() async throws {
            let payload = #"Data(("[\u{0}\"\u{0}\"\u{1}\"\u{0},\u{0}" + String(repeating: "[\u{0}", count: 200) + String(repeating: "]\u{0}", count: 201)).utf8)"#
            let stage = try AgentStage([fenced(paymentCard(payload))])
            try await stage.ask("let me pay")
            stage.click(.pay)
            await stage.wait(for: "unavailable")
            #expect(stage.host.approvals.isEmpty)
            #expect(stage.host.calls.isEmpty)
            await stage.close()
        }

        @Test func aPaymentStoppedOnScreenNeverRunsHoweverLateItIsApproved() async throws {
            let stage = try AgentStage([fenced(paymentCard())])
            try await stage.ask("let me pay")
            stage.click(.pay)
            await stage.wait("the approval") { stage.host.approvals.count == 1 }
            stage.click(.stop)
            await stage.wait(for: "stopped")
            stage.host.decide(true)
            try await Task.sleep(for: .milliseconds(100))
            #expect(stage.host.calls.isEmpty)
            await stage.close()
        }

        @Test func aCardClosedDuringTheApprovalNeverRunsItsPayment() async throws {
            let stage = try AgentStage([fenced(paymentCard())])
            try await stage.ask("let me pay")
            stage.click(.pay)
            await stage.wait("the approval") { stage.host.approvals.count == 1 }
            #expect(await stage.card?.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
            stage.host.decide(true)
            try await Task.sleep(for: .milliseconds(100))
            #expect(stage.host.calls.isEmpty)
        }

        @Test func aToolReplyNestedTooDeepFailsOnScreenAndTheCardKeepsWorking() async throws {
            let deep = (0..<100).reduce(JSONValue.integer(1)) { value, _ in .array([value]) }
            let stage = try AgentStage([fenced(paymentCard())], toolReply: deep)
            try await stage.ask("show my payments")
            stage.click(.history)
            await stage.wait(for: "unavailable")
            stage.click(.pay)
            await stage.wait("the approval") { stage.host.approvals.count == 1 }
            stage.host.decide(false)
            await stage.wait(for: "declined")
            await stage.close()
        }

        @Test func aCardNestedTooDeepIsReplacedByAWorkingOne() async throws {
            let nested = String(repeating: "VStack { ", count: 4_000) + "Text(\"a\")" + String(repeating: " }", count: 4_000)
            let deepCard = "import SwiftUI\n\nstruct ContentView: View {\n    var body: some View { \(nested) }\n}\n"
            let stage = try AgentStage([fenced(deepCard), fenced(paymentCard())])
            try await stage.ask("let me pay")
            #expect(stage.repairs.count == 1)
            #expect(stage.shown.contains("idle"))
            await stage.close()
        }

        @Test func anUpdateArrivesQuicklyAfterManyWaitsAreGivenUp() async throws {
            let stage = try AgentStage([fenced(paymentCard())], updateInterval: .seconds(1))
            try await stage.ask("follow the status")
            stage.click(.watch)
            await stage.wait(for: #""ready""#)
            for _ in 0..<8 { stage.click(.watch) }
            for _ in 0..<9 { stage.click(.unwatch) }
            stage.click(.watch)
            stage.toolbox.data.update("status", to: Data(#""paid""#.utf8))
            await stage.wait(for: #""paid""#, seconds: 3)
            await stage.close()
        }

        @Test func aStoppedAnswerMakesRoomForTheNextCard() async throws {
            let stage = try AgentStage([String(repeating: "waiting ", count: 2_000), fenced(paymentCard())], pause: .milliseconds(2))
            let first = Task { try await stage.ask("tell me a long story") }
            await stage.wait("the first words") { !stage.text.isEmpty }
            first.cancel()
            await stage.conversation.stop()
            try await stage.ask("let me pay")
            #expect(stage.shown.contains("idle"))
            await stage.close()
        }

        @Test func aClickOnApproveCountsOnlyAfterTheRequestWasReadable() async throws {
            var decisions: [Bool] = []
            let call = HostCall(name: "pay", payload: Data(#"{"amount": 5}"#.utf8))
            let approval = PendingApproval(id: UUID(), title: "Pays", call: call, readingTime: .seconds(4)) { decisions.append($0) }
            let panel = LiveSnapshot(ApprovalPanel(approval: approval), locate: { _, _ in nil })
            clickApprove(on: panel)
            #expect(ContinuousClock.now < approval.canBeApprovedAt)
            #expect(decisions.isEmpty)
            try await Task.sleep(until: approval.canBeApprovedAt, clock: .continuous)
            await clickApprove(on: panel) { !decisions.isEmpty }
            #expect(decisions == [true])
            panel.finish()
        }

        @Test func inputThatDoesNotFitMustBeScrolledToTheEndBeforeApprove() async throws {
            let host = ShowcaseHost()
            let long = JSONValue.object(["a": .string(String(repeating: "long text ", count: 200)), "price": .integer(900)])
            let answer = Task { await host.askForApproval(of: HostCall(name: "pay", payload: long.data())) }
            while host.pendingApproval == nil { await Task.yield() }
            let approval = try #require(host.pendingApproval)
            let panel = LiveSnapshot(ApprovalPanel(approval: approval), locate: { _, _ in nil })
            try await Task.sleep(until: approval.canBeApprovedAt + .milliseconds(200), clock: .continuous)
            _ = panel.frame(of: ControlKey(kind: .action, number: -1))
            clickApprove(on: panel)
            #expect(host.pendingApproval?.id == approval.id)
            _ = await panel.measure(.scroll(to: 100_000))
            _ = panel.frame(of: ControlKey(kind: .action, number: -1))
            await clickApprove(on: panel) { host.pendingApproval == nil }
            #expect(host.pendingApproval == nil)
            approval.decide(false)
            #expect(await answer.value)
            panel.finish()
        }
    }
}
