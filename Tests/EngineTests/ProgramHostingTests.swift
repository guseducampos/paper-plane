import PaperPlane
import Testing

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct ProgramHostingTests {
    private func session(_ source: String = """
        import SwiftUI
        struct ContentView: View {
            var body: some View { Text("Ready") }
        }
        """) throws -> ProgramSession {
        let result = compileProgram(source: source)
        let program: CompiledProgram? = if case .compiled(let compiled) = result { compiled } else { nil }
        return ProgramSession(try #require(program), lazyRows: .onDemand)
    }

    @Test func theSessionDoesNotKeepItsModelAlive() throws {
        let session = try session()
        defer { _ = session.close() }
        weak var released: ProgramModel?
        do {
            let model = try #require(session.makeProgramModel())
            released = model
            #expect(session.makeProgramModel() == nil)
            #expect(session.taskReady != nil)
            #expect(session.taskFinished != nil)
            #expect(model.node != nil)
        }
        #expect(released == nil)
    }

    @Test func theModelKeepsItsSessionAlive() throws {
        weak var retained: ProgramSession?
        var model: ProgramModel?
        do {
            let session = try session()
            retained = session
            model = try #require(session.makeProgramModel())
        }
        withExtendedLifetime(model) {
            #expect(retained != nil)
            _ = retained?.close()
        }
        model = nil
        #expect(retained == nil)
    }

    @Test func mountingPreservesAnExistingTaskReadyHandler() throws {
        let session = try session()
        defer { _ = session.close() }
        var delivered = false
        session.taskReady = { _ in delivered = true }
        #expect(session.makeProgramModel() == nil)
        session.taskReady?(.action(0))
        #expect(delivered)
        #expect(session.taskFinished == nil)
    }

    @Test func mountingPreservesAnExistingTaskFinishedHandler() throws {
        let session = try session()
        defer { _ = session.close() }
        var finished: Int?
        session.taskFinished = { finished = $0 }
        #expect(session.makeProgramModel() == nil)
        session.taskFinished?(17)
        #expect(finished == 17)
        #expect(session.taskReady == nil)
    }

    @Test func anInitialTrapCannotStartAView() throws {
        let session = try session("""
            import SwiftUI
            struct ContentView: View {
                let names: [String] = []
                var body: some View { Text(names[0]) }
            }
            """)
        defer { _ = session.close() }
        #expect(session.failure != nil)
        #expect(session.makeProgramModel() == nil)
        #expect(session.taskReady == nil)
        #expect(session.taskFinished == nil)
    }

    @Test func aMissingRootOrClosedSessionCannotStartAView() throws {
        let headless = try session("print(42)")
        defer { _ = headless.close() }
        #expect(headless.makeProgramModel() == nil)
        #expect(headless.taskReady == nil)
        let closed = try session()
        _ = closed.close()
        #expect(closed.makeProgramModel() == nil)
        #expect(closed.taskFinished == nil)
    }
}
}
