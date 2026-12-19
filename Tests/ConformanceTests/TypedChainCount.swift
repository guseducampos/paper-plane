import EngineSwiftUI
import Foundation
import Testing
import TestBootstrap

@MainActor
func expectTypedChainCountUnderTheTestLimit() {
    #expect(TypedChainBudget.spent < testTypedChainLimit(), "the typed chain budget reached the test limit, so later programs drew erased")
    #expect(TypedChainBudget.refusedCount == 0, "the process-wide typed chain budget refused a signature, so a later program drew in the round 46 shape")
    guard let path = ProcessInfo.processInfo.environment["PAPER_PLANE_TYPED_CHAIN_REPORT"] else { return }
    let line = "process \(getpid()) admitted \(TypedChainBudget.count) typed chain signatures for \(TypedChainBudget.spent) budget units\n"
    try? line.write(toFile: "\(path).\(getpid())", atomically: true, encoding: .utf8)
}
