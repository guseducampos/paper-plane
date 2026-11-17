import Engine
import EngineVM
import Foundation
import Testing

private final class HoldingTransport: NetworkTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var held: [@Sendable (NetworkResponse) -> Void] = []
    private var sentURLs: [String] = []

    var sent: [String] { lock.withLock { sentURLs } }

    private struct IgnoredCancel: NetworkCancellable {
        func cancel() {}
    }

    func send(
        _ request: NetworkRequest, limits: NetworkLimits, allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable {
        lock.withLock {
            sentURLs.append(request.url.absoluteString)
            held.append(completion)
        }
        return IgnoredCancel()
    }

    func invalidate() {}

    func releaseAll() {
        let taken = lock.withLock { () -> [@Sendable (NetworkResponse) -> Void] in
            defer { held = [] }
            return held
        }
        taken.forEach { $0(.failure(.cancelled)) }
    }
}

private let requestingProgram = """
struct ContentView: View {
    var body: some View {
        Button("Load") {
            Task {
                _ = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
            }
        }
    }
}
"""

private let imagePolicy = NetworkPolicy(allowedHosts: ["api.example.com", "images.example.com"])

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct ImageSlotTests {
    private func waitUntil(_ condition: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(5)
        while !condition(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    private func startLoads(_ session: ProgramSession, _ count: Int, from first: Int = 0) -> [Task<LoadedImage?, Never>] {
        (first..<first + count).map { index in Task { await session.loadImage("https://images.example.com/\(index).png") } }
    }

    @Test func imageLoadsAndProgramRequestsShareTheConcurrencyLimit() async throws {
        let transport = HoldingTransport()
        let harness = try #require(NetworkHarness(requestingProgram, policy: imagePolicy, transport: transport))
        let loads = startLoads(harness.session, 6)
        await waitUntil { transport.sent.count == 6 }
        await harness.press()
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(5))
            harness.clock.advance(by: .zero)
            await harness.deliver()
        }
        #expect(transport.sent.count == 6)
        #expect(!transport.sent.contains("https://api.example.com/posts"))
        transport.releaseAll()
        await harness.settle { transport.sent.contains("https://api.example.com/posts") }
        #expect(transport.sent.contains("https://api.example.com/posts"))
        for load in loads { _ = await load.value }
        transport.releaseAll()
        _ = harness.session.close()
    }

    @Test func aWaitingImageLoadEndsWhenItsTaskIsCancelled() async throws {
        let transport = HoldingTransport()
        let harness = try #require(NetworkHarness(requestingProgram, policy: imagePolicy, transport: transport))
        let loads = startLoads(harness.session, 6)
        await waitUntil { transport.sent.count == 6 }
        let waiting = startLoads(harness.session, 1, from: 6)[0]
        try? await Task.sleep(for: .milliseconds(20))
        waiting.cancel()
        let finished = Task { await waiting.value }
        try? await Task.sleep(for: .milliseconds(50))
        #expect(await finished.value == nil)
        #expect(transport.sent.count == 6)
        transport.releaseAll()
        for load in loads { _ = await load.value }
        _ = harness.session.close()
    }

    @Test func cancellingALoadFreesItsSlotEvenWhenTheTransportNeverAnswers() async throws {
        let transport = HoldingTransport()
        let harness = try #require(NetworkHarness(requestingProgram, policy: imagePolicy, transport: transport))
        let loads = startLoads(harness.session, 6)
        await waitUntil { transport.sent.count == 6 }
        loads[0].cancel()
        #expect(await loads[0].value == nil)
        let next = startLoads(harness.session, 1, from: 6)
        await waitUntil { transport.sent.count == 7 }
        #expect(transport.sent.count == 7)
        transport.releaseAll()
        for load in loads + next { _ = await load.value }
        _ = harness.session.close()
    }
}
}
