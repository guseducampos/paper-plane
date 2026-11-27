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

@MainActor
func checkLiveWindowsLeaveNoThreadsBehind() async throws {
    guard case .compiled(let compiled) = compileProgram(source: windowProgram) else {
        Issue.record("the program was rejected")
        return
    }
    let before = threadCount()
    for _ in 0..<20 {
        let live = try #require(LiveProgram(compiled))
        _ = await live.waitUntilIdle()
        _ = live.finish()
    }
    try await Task.sleep(for: .milliseconds(500))
    let after = threadCount()
    #expect(after - before < 5, "20 live windows left \(after - before) threads behind, each blocked in an NSAnimation that never ends, which exhausts the dispatch worker pool")
    let ran = await withCheckedContinuation { (finished: CheckedContinuation<Bool, Never>) in
        let gate = DispatchQueue(label: "probe")
        let lock = NSLock()
        var answered = false
        func answer(_ value: Bool) {
            let first = lock.withLock { () -> Bool in
                defer { answered = true }
                return !answered
            }
            if first { finished.resume(returning: value) }
        }
        DispatchQueue.global().async { answer(true) }
        gate.asyncAfter(deadline: .now() + 2) { answer(false) }
    }
    #expect(ran, "the global dispatch queue did not run work within 2 seconds")
}
