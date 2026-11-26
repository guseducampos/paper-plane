import Engine
import Testing

private func choiceProgram(_ members: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        let flag = false

    \(members)
    }
    """
}

private func expectRejectedOrRendered(_ source: String, depth: Int) {
    switch compileProgram(source: source) {
    case .rejected(let diagnostics):
        #expect(!diagnostics.isEmpty)
    case .compiled(let compiled):
        let result = evaluateRootView(compiled)
        guard case .rendered = result.outcome else {
            Issue.record("depth \(depth) was accepted but did not render")
            return
        }
    }
}

@Test(arguments: [10, 100, 1_000, 5_000])
func ternariesOfViewsNestedInTheElseBranchStopOrRender(depth: Int) {
    let chain = String(repeating: "flag ? Circle() : ", count: depth) + "Circle()"
    let source = choiceProgram("""
        var body: some View {
            VStack {
                \(chain)
            }
        }
    """)
    expectRejectedOrRendered(source, depth: depth)
}

@Test(arguments: [10, 100, 1_000, 5_000])
func ternariesOfViewsNestedInTheThenBranchStopOrRender(depth: Int) {
    let chain = String(repeating: "(flag ? ", count: depth) + "Circle()" + String(repeating: " : Circle())", count: depth)
    let source = choiceProgram("""
        var body: some View {
            VStack {
                \(chain)
            }
        }
    """)
    expectRejectedOrRendered(source, depth: depth)
}

@Test(arguments: [10, 100, 1_000, 5_000])
func longElseIfExpressionChainsStopOrRender(depth: Int) {
    let chain = String(repeating: "if flag { Circle() } else ", count: depth) + "{ Circle() }"
    let source = choiceProgram("""
        var shape: some View {
            \(chain)
        }

        var body: some View {
            VStack {
                shape
            }
        }
    """)
    expectRejectedOrRendered(source, depth: depth)
}

@Test func ternaryChainsPastTheViewDepthLimitAreRejectedAsNestedTooDeeply() {
    let chain = String(repeating: "flag ? Circle() : ", count: 200) + "Circle()"
    let source = choiceProgram("""
        var body: some View {
            VStack {
                \(chain)
            }
        }
    """)
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("a choice of views nested 200 deep was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("nested too deeply") })
}
