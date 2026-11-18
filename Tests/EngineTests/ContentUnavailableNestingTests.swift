import Engine
import EngineBytecode
import EngineVM
import Testing

private func unavailableNestingOutcome(_ body: String) -> ViewOutcome? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body, platform: .macOS) else { return nil }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    return session.outcome
}

private func chainedExtensionProgram(_ count: Int) -> String {
    """
    extension View {
        func unavailable() -> some View {
            ContentUnavailableView { self }
        }
    }

    struct ContentView: View {
        var body: some View {
            Text("deep")\(String(repeating: ".unavailable()", count: count))
        }
    }
    """
}

private func chainedModifierProgram(_ count: Int) -> String {
    """
    struct Unavailable: ViewModifier {
        func body(content: Content) -> some View {
            ContentUnavailableView { content }
        }
    }

    struct ContentView: View {
        var body: some View {
            Text("deep")\(String(repeating: ".modifier(Unavailable())", count: count))
        }
    }
    """
}

private func isUnavailableNestingTrap(_ outcome: ViewOutcome?) -> Bool {
    guard case .trapped(let trap) = outcome else { return false }
    return trap.reason == TrapReason.unavailableViewsNestedTooDeeply.message
}

private func isRendered(_ outcome: ViewOutcome?) -> Bool {
    if case .rendered = outcome { return true }
    return false
}

private func chainedProgram(_ shape: String, _ count: Int) -> String {
    shape == "modifier" ? chainedModifierProgram(count) : chainedExtensionProgram(count)
}

@Test(arguments: ["extension", "modifier"])
func contentUnavailableViewsNestedThroughSelfOrContentStopAtTheLimitOnMacOS(_ shape: String) {
    let program = { chainedProgram(shape, $0) }
    #expect(isRendered(unavailableNestingOutcome(program(maximumUnavailableViewNesting))))
    #expect(isUnavailableNestingTrap(unavailableNestingOutcome(program(maximumUnavailableViewNesting + 1))))
    #expect(isUnavailableNestingTrap(unavailableNestingOutcome(program(13))))
}

@Test func contentUnavailableViewsNestOnIOSWithoutTheMacOSLimit() {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + chainedExtensionProgram(maximumUnavailableViewNesting + 1), platform: .iOS) else {
        Issue.record("expected the program to compile for iOS")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    #expect(isRendered(session.outcome))
}

private func chainedLabelStyleProgram(_ count: Int, wrapper: String) -> String {
    """
    struct Wrapped: LabelStyle {
        func makeBody(configuration: Configuration) -> some View {
            \(wrapper) { configuration.title }
        }
    }

    extension View {
        func wrapped() -> some View {
            Label { self } icon: { Image(systemName: "star") }.labelStyle(Wrapped())
        }
    }

    struct ContentView: View {
        var body: some View {
            Text("deep")\(String(repeating: ".wrapped()", count: count))
        }
    }
    """
}

private func buttonStyleAroundStacksProgram(_ count: Int) -> String {
    """
    struct Wrapped: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            NavigationStack { configuration.label }
        }
    }

    extension View {
        func stacked() -> some View {
            NavigationStack { self }
        }
    }

    struct ContentView: View {
        var body: some View {
            Button { } label: { Text("deep")\(String(repeating: ".stacked()", count: count - 1)) }.buttonStyle(Wrapped())
        }
    }
    """
}

private func isContainerNestingTrap(_ outcome: ViewOutcome?) -> Bool {
    guard case .trapped(let trap) = outcome else { return false }
    return trap.reason == TrapReason.containersNestedTooDeeply.message
}

@Test func contentUnavailableViewsNestedThroughACustomLabelStyleStopAtTheLimitOnMacOS() {
    let program = { chainedLabelStyleProgram($0, wrapper: "ContentUnavailableView") }
    #expect(isRendered(unavailableNestingOutcome(program(maximumUnavailableViewNesting))))
    #expect(isUnavailableNestingTrap(unavailableNestingOutcome(program(maximumUnavailableViewNesting + 1))))
}

@Test func containersNestedThroughCustomStylesStopAtTheLimit() {
    let labelProgram = { chainedLabelStyleProgram($0, wrapper: "NavigationStack") }
    #expect(isRendered(unavailableNestingOutcome(labelProgram(maximumCostlyContainerNesting))))
    #expect(isContainerNestingTrap(unavailableNestingOutcome(labelProgram(maximumCostlyContainerNesting + 1))))
    #expect(isRendered(unavailableNestingOutcome(buttonStyleAroundStacksProgram(maximumCostlyContainerNesting))))
    #expect(isContainerNestingTrap(unavailableNestingOutcome(buttonStyleAroundStacksProgram(maximumCostlyContainerNesting + 1))))
}
