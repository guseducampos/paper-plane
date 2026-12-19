import Engine
import EngineHarness
import Foundation
import Testing

private func threadCount() -> Int {
    var list: thread_act_array_t?
    var count: mach_msg_type_number_t = 0
    task_threads(mach_task_self_, &list, &count)
    if let list {
        vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: list)), vm_size_t(Int(count) * MemoryLayout<thread_act_t>.stride))
    }
    return Int(count)
}

private let windowProgram = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Add \\(count)") { count += 1 }
            .padding()
    }
}
"""

private final class Answer: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Bool, Never>?

    init(_ continuation: CheckedContinuation<Bool, Never>) {
        self.continuation = continuation
    }

    func give(_ value: Bool) {
        let waiting = lock.withLock { () -> CheckedContinuation<Bool, Never>? in
            defer { continuation = nil }
            return continuation
        }
        waiting?.resume(returning: value)
    }
}

private func globalQueueRuns(within limit: DispatchTimeInterval) async -> Bool {
    await withCheckedContinuation { continuation in
        let answer = Answer(continuation)
        DispatchQueue.global().async { answer.give(true) }
        DispatchQueue(label: "paperplane.tests.queue-probe").asyncAfter(deadline: .now() + limit) { answer.give(false) }
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct LiveWindowThreadTests {
    @Test func liveWindowsOpenedOneAfterAnotherLeaveTheDispatchPoolFree() async throws {
        guard case .compiled(let compiled) = compileProgram(source: windowProgram) else {
            Issue.record("the program was rejected")
            return
        }
        let warmUp = try #require(LiveProgram(compiled))
        _ = await warmUp.waitUntilIdle()
        _ = await warmUp.finish()
        try await Task.sleep(for: .milliseconds(200))
        let before = threadCount()
        let started = ContinuousClock.now
        for _ in 0..<80 {
            let live = try #require(LiveProgram(compiled))
            _ = await live.waitUntilIdle()
            _ = await live.finish()
        }
        let elapsed = ContinuousClock.now - started
        #expect(await globalQueueRuns(within: .seconds(2)), "after 80 live windows the global dispatch queue ran nothing within 2 seconds")
        #expect(threadCount() - before < 20, "80 live windows left \(threadCount() - before) threads behind")
        #expect(elapsed < .seconds(20), "80 live windows took \(elapsed)")
    }
}
}
