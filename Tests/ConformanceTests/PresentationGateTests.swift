import Engine
import EngineBytecode
import EngineVM
@testable import EngineSwiftUI
import Foundation
import Testing

@MainActor
private final class Flag {
    var isSet = false
}

@MainActor
private func firstNode() -> ViewNode? {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View { Text("Gate") }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let node) = ProgramSession(compiled).outcome else { return nil }
    return node
}

@MainActor
private func waitFor(_ flag: Flag, seconds: Double = 2) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(seconds)
    while !flag.isSet, ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(5))
    }
    return flag.isSet
}

@MainActor
@Suite(.serialized)
struct PresentationGateTests {
    @Test func switchingASheetItemCountsAsANewPresentation() {
        let gate = PresentationGate { _ in }
        let allowed = (0..<200).filter { gate.allows(7, identity: .number($0)) }.count
        #expect(allowed == maximumPresentationsPerWindow)
        #expect(gate.isRefusing)
    }

    @Test func showingTheSameItemAgainIsNotANewPresentation() {
        let gate = PresentationGate { _ in }
        let allowed = (0..<200).filter { _ in gate.allows(7, identity: .number(3)) }.count
        #expect(allowed == 200)
        #expect(!gate.isRefusing)
    }

    @Test func stoppingForTooManyPresentationsEndsSuspendedTasksAndReleasesTheModel() async throws {
        let first = try #require(firstNode())
        let finished = Flag()
        weak var released: ProgramModel?
        var task: Task<Void, Never>?
        do {
            let model = ProgramModel(node: first) { _ in first }
            released = model
            task = Task { @MainActor in
                await model.runTask(1)
                finished.isSet = true
            }
            try await Task.sleep(for: .milliseconds(30))
            #expect(!finished.isSet)
            for key in 0...maximumPresentationsPerWindow {
                _ = model.presentationGate.allows(key, identity: .flag)
            }
            let stopped = Flag()
            RunLoop.main.perform { MainActor.assumeIsolated { stopped.isSet = true } }
            #expect(await waitFor(stopped))
            #expect(model.hasStoppedForTheBridge)
        }
        task?.cancel()
        #expect(await waitFor(finished))
        task = nil
        try await Task.sleep(for: .milliseconds(30))
        #expect(released == nil)
    }

    @Test func aTaskStartedAfterTheBridgeStoppedReturnsAtOnce() async throws {
        let first = try #require(firstNode())
        let model = ProgramModel(node: first) { _ in first }
        for key in 0...maximumPresentationsPerWindow {
            _ = model.presentationGate.allows(key, identity: .flag)
        }
        let stopped = Flag()
        RunLoop.main.perform { MainActor.assumeIsolated { stopped.isSet = true } }
        #expect(await waitFor(stopped))
        let finished = Flag()
        let task = Task { @MainActor in
            await model.runTask(2)
            finished.isSet = true
        }
        #expect(await waitFor(finished))
        task.cancel()
    }
}

@MainActor
@Test func aNativeStackAnswersOnlyThePathWritesSwiftUIMakes() {
    let keys = NativeStackKeys()
    var pushedLinks: [Int] = []
    var poppedLevels: [Int] = []
    let writes = NativeStackWrites(pushLink: { pushedLinks.append($0) }, pop: { poppedLevels.append($0) })
    keys.show([.screen(1), .screen(2)], answering: writes)
    #expect(keys.path == [.screen(1), .screen(2)])
    #expect(pushedLinks.isEmpty && poppedLevels.isEmpty)
    keys.path = []
    #expect(poppedLevels == [2])
    keys.show([.screen(1)], answering: writes)
    keys.path = [.screen(1), .link(7)]
    #expect(pushedLinks == [7])
    #expect(keys.pending == .link(7))
    keys.show([], answering: writes)
    keys.path = [.screen(9)]
    #expect(pushedLinks == [7])
    #expect(poppedLevels == [2])
}

@MainActor
@Test func aNativeStackAnswersEachWriteRelativeToTheLatestPath() {
    let keys = NativeStackKeys()
    var pushedLinks: [Int] = []
    var poppedLevels: [Int] = []
    let writes = NativeStackWrites(pushLink: { pushedLinks.append($0) }, pop: { poppedLevels.append($0) })
    keys.show([.screen(1)], answering: writes)
    keys.path = [.screen(1), .link(7)]
    keys.path = [.screen(1)]
    #expect(pushedLinks == [7])
    #expect(poppedLevels == [1])
}

@MainActor
@Test func aPoppedNativeScreenKeepsItsContentUntilTheNextPush() {
    let keys = NativeStackKeys()
    let first = NavigationLevel(serial: 1, views: [ViewNode(api: 1, arguments: [.string("first")])])
    let second = NavigationLevel(serial: 2, views: [ViewNode(api: 1, arguments: [.string("second")])])
    let third = NavigationLevel(serial: 3, views: [ViewNode(api: 1, arguments: [.string("third")])])
    let pushed = keys.levels(for: [.screen(1), .screen(2)], [first, second])
    #expect(pushed[.screen(2)]?.views.first?.string(0) == "second")
    let popped = keys.levels(for: [.screen(1)], [first])
    #expect(popped[.screen(2)]?.views.first?.string(0) == "second")
    #expect(popped[.screen(2)]?.serial == 2)
    let renderedAgain = keys.levels(for: [.screen(1)], [first])
    #expect(renderedAgain[.screen(2)]?.views.first?.string(0) == "second")
    let pushedAgain = keys.levels(for: [.screen(1), .screen(3)], [first, third])
    #expect(pushedAgain[.screen(2)] == nil)
    #expect(pushedAgain[.screen(3)]?.views.first?.string(0) == "third")
}

@MainActor
@Test func aLinkPushTheEngineRefusedLeavesNoKeyForTheNextScreen() {
    let keys = NativeStackKeys()
    let writes = NativeStackWrites(pushLink: { _ in }, pop: { _ in })
    keys.show([], answering: writes)
    keys.path = [.link(7)]
    keys.show(keys.entries(for: []), answering: writes)
    #expect(keys.pending == nil)
    #expect(keys.entries(for: [NavigationLevel(serial: 3, views: [])]) == [.screen(3)])
}

private func nativeScreen(_ serial: Int, text: String) -> ViewNode {
    let content = ViewNode(api: 1, arguments: [.string(text)])
    return ViewNode(api: navigationScreenViewAPI, arguments: [nil, .views([content]), .int(serial), .bool(true), .int(0)])
}

private func nativeTree(showing screen: ViewNode?, serial: Int) -> ViewNode {
    let receiver = ViewNode(api: 1, arguments: [.string("root")])
    let site = ViewNode(api: navigationDestinationSiteViewAPI, arguments: [.view(receiver), .int(screen == nil ? -1 : serial), .int(7), nil, .bool(false), .int(0)])
    let link = ViewNode(
        api: navigationLinkViewAPI,
        arguments: [.views([receiver]), nil, nil, nil, nil, .int(screen == nil ? -1 : serial), nil, .int(9)]
    )
    return ViewNode(api: 1, arguments: [.views([site, link] + (screen.map { [$0] } ?? []))])
}

@MainActor
@Test func aClosedNativeScreenLeavesNothingInTheRegistry() {
    let registry = NativeNavigationRegistry()
    registry.noteInUse()
    for serial in 1...1_000 {
        registry.refresh(from: nativeTree(showing: nativeScreen(serial, text: "shown"), serial: serial), announcing: true)
        let box = registry.box(for: serial, showing: [])
        #expect(box.views.first?.string(0) == "shown")
        #expect(registry.isSiteShown(7) && registry.isLinkPushed(9))
        #expect(registry.screenRevisions.revision(of: serial) == 0)
        registry.refresh(from: nativeTree(showing: nativeScreen(serial, text: "changed"), serial: serial), announcing: false)
        #expect(box.views.first?.string(0) == "changed")
        #expect(registry.screenRevisions.revision(of: serial) > 0)
        registry.refresh(from: nativeTree(showing: nil, serial: serial), announcing: true)
        #expect(!registry.isSiteShown(7) && !registry.isLinkPushed(9))
        #expect(registry.heldEntryCount == 0)
    }
}
