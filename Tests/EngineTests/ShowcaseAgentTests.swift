import AppKit
import Engine
import Foundation
import EngineVM
import PaperPlane
@testable import PaperPlaneShowcase
import SwiftUI
import Testing

@MainActor
private final class ShowcaseStage {
    let host = ShowcaseHost()
    private let window: NSWindow
    private let view: NSHostingView<ShowcaseDetailStage>

    init(_ demo: ShowcaseDemo) {
        host.select(demo)
        view = NSHostingView(rootView: ShowcaseDetailStage(host: host, demo: demo))
        window = NSWindow(contentRect: NSRect(x: -20_000, y: -20_000, width: 760, height: 900), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        window.orderFrontRegardless()
    }

    func close() {
        window.orderOut(nil)
        window.contentView = nil
        _ = host.session?.close()
    }

    func wait(_ what: String, for seconds: Int = 15, until isDone: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(seconds)
        while !isDone(), ContinuousClock.now < deadline { try? await Task.sleep(for: .milliseconds(20)) }
        #expect(isDone(), "\(what): \(texts)")
    }

    var texts: [String] {
        host.model?.node.map(strings) ?? []
    }

    func press(containing text: String) {
        guard let node = host.model?.node, let action = action(in: node, containing: text) else {
            Issue.record("no button contains \(text): \(texts)")
            return
        }
        host.model?.perform(action)
    }

    private func children(of node: ViewNode) -> [ViewNode] {
        node.arguments.flatMap { argument -> [ViewNode] in
            switch argument {
            case .view(let child)?: [child]
            case .views(let children)?: children
            default: []
            }
        }
    }

    private func strings(in node: ViewNode) -> [String] {
        node.arguments.compactMap { if case .string(let text)? = $0 { text } else { nil } } + children(of: node).flatMap(strings)
    }

    private func action(in node: ViewNode, containing text: String) -> Int? {
        for child in children(of: node) {
            if let found = action(in: child, containing: text) { return found }
        }
        let own = node.arguments.compactMap { if case .action(let action)? = $0 { action } else { nil } }
        return strings(in: node).contains { $0.contains(text) } ? own.first : nil
    }
}

extension OneAtATimeOnTheMainActor {
    @MainActor
    @Suite struct ShowcaseAgent {
        @Test func theBookingDemoRunsFromTheQuestionToTheFollowUp() async throws {
            let stage = ShowcaseStage(BookingAgentDemo.demo(pace: 0.1))
            defer { stage.close() }
            await stage.wait("the card and its search") { stage.texts.contains("TAP Air Portugal") && !stage.host.streaming.isStreaming }
            #expect(stage.host.agentText.hasPrefix("Here are Friday's flights"))
            #expect(!stage.texts.contains("Delta"))
            stage.press(containing: "TAP Air Portugal")
            await stage.wait("the selection") { stage.host.session?.stateSnapshot().json.text().contains(#""selection":"TP 204""#) == true }

            stage.press(containing: "Book")
            await stage.wait("the approval") { stage.host.pendingApproval != nil }
            #expect(stage.host.pendingApproval?.details.map(\.value) == ["TP 204", "612"])
            stage.host.pendingApproval?.decide(false)
            await stage.wait("the refusal") { stage.texts.contains("Nothing was booked.") }

            stage.press(containing: "Book")
            await stage.wait("the second approval") { stage.host.pendingApproval != nil }
            stage.host.pendingApproval?.approve(at: .now + PendingApproval.readingTime)
            await stage.wait("the booking") { stage.texts.contains("QX7-LIS") }
            await stage.wait("the gate") { stage.texts.contains("B 31") }

            stage.press(containing: "Ask about baggage")
            await stage.wait("the follow-up") { stage.host.agentAnswers[0]?.hasSuffix("check-in opens.") == true }
            #expect(stage.host.chatFollowUps == ["What baggage is included?"])
            #expect(stage.host.events.contains { $0.kind == .agent && $0.detail.contains("QX7-LIS") })
            await stage.wait("boarding") { stage.texts.contains("Boarding") }
        }

        @Test func anActionThatJustAppearedCannotBeApprovedByAccident() async throws {
            let host = ShowcaseHost()
            func ask(_ name: String) async -> (approval: PendingApproval?, answer: Task<Bool, Never>) {
                let earlier = host.pendingApproval?.id
                let answer = Task { await host.askForApproval(of: HostCall(name: name, payload: Data("{}".utf8))) }
                while host.pendingApproval == nil || host.pendingApproval?.id == earlier { await Task.yield() }
                return (host.pendingApproval, answer)
            }
            let first = await ask("first")
            let second = await ask("second")
            #expect(await first.answer.value == false)
            let shown = try #require(second.approval)
            shown.approve(at: shown.shownAt + .milliseconds(100))
            #expect(host.pendingApproval?.id == shown.id)
            shown.approve(at: shown.canBeApprovedAt)
            #expect(host.pendingApproval == nil)
            #expect(await second.answer.value)
        }

        @Test func anUnfinishedCardLeavesTheScreenWhenItsRepairIsOnlyText() async throws {
            let card = """
            import SwiftUI

            struct ContentView: View {
                var body: some View { Text("Half a card") }
            }

            // \(String(repeating: "still writing ", count: 200))
            struct Broken: View {
                var body: some View { Text("b").missingModifier() }
            }

            """
            let script = AgentScript(manifestJSON: "{}", hostData: [:], replies: ["Here:\n```swift card\n\(card)```", "It is 3."], tools: { _ in [:] })
            let stage = ShowcaseStage(BookingAgentDemo.demo(running: script))
            defer { stage.close() }
            await stage.wait("the unfinished card") { stage.texts.contains("Half a card") }
            await stage.wait("the end of the answer") { !stage.host.streaming.isStreaming }
            #expect(stage.host.agentText.hasSuffix("It is 3."))
            #expect(stage.host.model == nil)
            #expect(stage.host.session == nil)
        }
    }
}

@Test func anApprovalShowsInputThatIsNotAnObject() {
    let approval = PendingApproval(id: UUID(), title: "Pays", call: HostCall(name: "pay", payload: Data("[1, 2]".utf8))) { _ in }
    #expect(approval.details.map(\.name) == ["input"])
    #expect(approval.details.map(\.value) == ["[1,2]"])
}

@Test func anApprovalShowsLineBreaksInsteadOfHidingWhatFollows() {
    let call = HostCall(name: "send", payload: Data(#"{"note": "\n\n\n\nand pay 900", "to": "Ada"}"#.utf8))
    let approval = PendingApproval(id: UUID(), title: "Sends", call: call) { _ in }
    #expect(approval.details.map(\.value) == [#""\n\n\n\nand pay 900""#, "Ada"])
}
