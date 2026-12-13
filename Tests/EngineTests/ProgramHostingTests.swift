import DynamicUI
import Testing

@MainActor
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

    @Test func aModelOwnsTheSessionUntilTheHostReleasesIt() throws {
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

    @Test func mountingPreservesExistingTaskHandlers() throws {
        let session = try session()
        defer { _ = session.close() }
        var finished: Int?
        session.taskFinished = { finished = $0 }
        #expect(session.makeProgramModel() == nil)
        session.taskFinished?(17)
        #expect(finished == 17)
        #expect(session.taskReady == nil)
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
