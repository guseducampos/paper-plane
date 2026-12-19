import Foundation
import Testing
import TestBootstrap

@Test("The engine test process lifts the typed chain budget before any test draws")
func engineTestProcessLiftsTheChainBudget() {
    #expect(ProcessInfo.processInfo.environment["PAPER_PLANE_TYPED_CHAIN_LIMIT"] == String(testTypedChainLimit()))
}
