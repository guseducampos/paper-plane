import Capabilities
import Engine
import Foundation
import Testing

@Suite
struct HostCapabilityTests {
    @Test
    func decodesJSONFromHostDataAndReadsPlainText() {
        let source = """
        import Capabilities
        import SwiftUI

        struct Item: Decodable {
            let name: String
            let amount: Int
        }

        let raw = try! await HostData.read("items")
        let items = try! JSONDecoder().decode([Item].self, from: raw)
        let summary = try! await HostData.text("summary")
        print(summary, items.count, items[0].name, items[1].amount)
        """
        let provider = FixedHostDataProvider(strings: [
            "items": #"[{"name":"Coffee","amount":5},{"name":"Books","amount":24}]"#,
            "summary": "Q4",
        ])
        let result = runProgram(
            source: source,
            capabilities: CapabilityAccess(hostData: .granted(provider))
        )
        #expect(result.output == "Q4 2 Coffee 24\n")
        if case .completed = result.outcome {} else {
            Issue.record("expected completed, got \(result.outcome)")
        }
        #expect(result.capabilityRefusals.isEmpty)
    }

    @Test
    func reportsDeniedAndUnavailableHostDataFailures() {
        let source = """
        import SwiftUI
        import Capabilities

        do {
            _ = try await HostData.text("missing")
        } catch let error as HostData.Failure {
            print(error, error.localizedDescription)
        } catch {
            print("other")
        }
        """
        let denied = runProgram(source: source)
        #expect(denied.output == "denied Host data access was denied.\n")
        #expect(denied.capabilityRefusals == [CapabilityRefusal(capability: .hostData, reason: .notGranted)])

        let missing = runProgram(
            source: source,
            capabilities: CapabilityAccess(hostData: .granted(FixedHostDataProvider(strings: ["present": "ok"])))
        )
        #expect(missing.output == "unavailable The requested host data is unavailable.\n")
        #expect(missing.capabilityRefusals.isEmpty)
    }

    @Test
    func deliversHostActionsAndEnforcesLimitsAndGrants() {
        let source = """
        import Capabilities

        try! await Host.sendPrompt("Explain Q3 drop")
        try! await Host.emit("filter", payload: "category=food")
        try! await Host.copy("Total: $42")
        print("done")
        """
        let recorder = RecordingHostProvider()
        let result = runProgram(
            source: source,
            capabilities: CapabilityAccess(host: .granted(recorder))
        )
        #expect(result.output == "done\n")
        #expect(recorder.actions == [
            .prompt("Explain Q3 drop"),
            .emit(name: "filter", payload: "category=food"),
            .copy("Total: $42"),
        ])

        var tightLimits = HostLimits()
        tightLimits.maximumPayloadBytes = 4
        let oversized = runProgram(
            source: """
            import SwiftUI
            import Capabilities
            do {
                try await Host.copy("too long")
            } catch let error as Host.Failure {
                print(error, error.localizedDescription)
            } catch {}
            """,
            capabilities: CapabilityAccess(host: .granted(RecordingHostProvider(), limits: tightLimits))
        )
        #expect(oversized.output == "unavailable The host action is unavailable.\n")
        #expect(oversized.capabilityRefusals == [CapabilityRefusal(capability: .host, reason: .payloadTooLarge)])

        var rateLimits = HostLimits()
        rateLimits.maximumRequestsPerMinute = 1
        let rateLimited = runProgram(
            source: """
            import Capabilities
            do {
                try await Host.copy("1")
                try await Host.copy("2")
            } catch let error as Host.Failure {
                print(error)
            } catch {}
            """,
            capabilities: CapabilityAccess(host: .granted(RecordingHostProvider(), limits: rateLimits))
        )
        #expect(rateLimited.output == "unavailable\n")
        #expect(rateLimited.capabilityRefusals == [CapabilityRefusal(capability: .host, reason: .tooManyRequests)])
    }

    @Test
    @MainActor
    func hostDataAndHostActionsWorkInsideSwiftUISession() async {
        let source = """
        import Capabilities
        import SwiftUI

        struct Metric: Decodable {
            let title: String
            let value: Int
        }

        struct ContentView: View {
            @State private var label = "loading"

            var body: some View {
                VStack {
                    Text(label)
                    Button("Follow up") {
                        Task {
                            try? await Host.sendPrompt("Tell me more about \\(label)")
                        }
                    }
                }
                .task {
                    if let data = try? await HostData.read("metric"),
                       let metric = try? JSONDecoder().decode(Metric.self, from: data) {
                        label = "\\(metric.title)=\\(metric.value)"
                    }
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected program to compile")
            return
        }
        let clock = ManualClock()
        let recorder = RecordingHostProvider()
        let dataProvider = FixedHostDataProvider(strings: ["metric": #"{"title":"ARR","value":99}"#])
        let session = ProgramSession(
            compiled,
            capabilities: CapabilityAccess(
                hostData: .granted(dataProvider),
                host: .granted(recorder)
            )
        )
        session.clock = clock
        var pendingEvents: [ProgramEvent] = []
        session.taskReady = { event in pendingEvents.append(event) }

        func drain() async {
            var rounds = 0
            while !pendingEvents.isEmpty, rounds < 200 {
                rounds += 1
                let batch = pendingEvents
                pendingEvents = []
                _ = await session.handle(batch)
            }
        }

        func settle() async {
            let deadline = ContinuousClock.now + .seconds(5)
            while session.liveTaskCount > 0, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
                clock.advance(by: .zero)
                await drain()
            }
        }

        guard case .rendered(let initial) = session.outcome,
              let taskAction = findTaskAction(in: initial) else {
            Issue.record("expected initial view with task")
            return
        }
        _ = await session.handle([.startTask(action: taskAction, token: 1)])
        await drain()
        await settle()
        guard case .rendered(let loaded) = session.outcome else {
            Issue.record("expected rendered view after task")
            return
        }
        #expect(allStrings(in: loaded).contains("ARR=99"))

        if let buttonAction = firstButtonAction(in: loaded) {
            _ = await session.handle([.action(buttonAction)])
            await drain()
            await settle()
        } else {
            Issue.record("expected button action")
        }
        #expect(recorder.actions == [.prompt("Tell me more about ARR=99")])
        #expect(await session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test
    func matchesSwiftcWithCapabilitiesStubFixtures() async throws {
        let source = """
        import SwiftUI
        import Capabilities

        struct Report: Decodable {
            let score: Int
            let label: String
        }

        do {
            let raw = try await HostData.read("report")
            let report = try JSONDecoder().decode(Report.self, from: raw)
            let note = try await HostData.text("note")
            print("data:", report.label, report.score, note)
        } catch let error as HostData.Failure {
            print("data-err:", error, error.localizedDescription)
        } catch {
            print("data-err:", error.localizedDescription)
        }

        do {
            let _ = try await HostData.text("missing")
            print("unexpected")
        } catch let error as HostData.Failure {
            print("missing:", error == .unavailable, error.localizedDescription)
        } catch {
            print("other:", error)
        }

        do {
            try await Host.sendPrompt("Next step")
            try await Host.emit("save", payload: "ok")
            try await Host.copy("copied")
            print("host: ok")
        } catch {
            print("host-err:", error, error.localizedDescription)
        }
        """

        let dataMap: [String: String] = [
            "report": #"{"score":42,"label":"Q4"}"#,
            "note": "steady"
        ]
        let fixtureJSON = String(decoding: try JSONSerialization.data(withJSONObject: dataMap), as: UTF8.self)
        let dataProvider = FixedHostDataProvider(strings: dataMap)
        let recorder = RecordingHostProvider()
        let engineResult = runProgram(
            source: source,
            capabilities: CapabilityAccess(
                hostData: .granted(dataProvider),
                host: .granted(recorder)
            )
        )
        if case .completed = engineResult.outcome {
        } else {
            Issue.record("expected completed, got \(engineResult.outcome)")
        }
        #expect(recorder.actions == [.prompt("Next step"), .emit(name: "save", payload: "ok"), .copy("copied")])

        let deniedEngineResult = runProgram(source: source, capabilities: .none)
        if case .completed = deniedEngineResult.outcome {
        } else {
            Issue.record("expected completed, got \(deniedEngineResult.outcome)")
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "paperplane-host-cap-parity-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let capDir = packageRoot.appending(path: "Sources/Capabilities")
        let capFiles = try FileManager.default.contentsOfDirectory(at: capDir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
            .map(\.path)
            .sorted()

        let moduleLib = tempDir.appending(path: "libCapabilities.a")
        let buildStub = Process()
        buildStub.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        buildStub.arguments = [
            "swiftc", "-swift-version", "6", "-parse-as-library",
            "-emit-library", "-static", "-emit-module",
            "-module-name", "Capabilities",
            "-emit-module-path", tempDir.appending(path: "Capabilities.swiftmodule").path,
            "-o", moduleLib.path
        ] + capFiles
        let stubErr = Pipe()
        buildStub.standardError = stubErr
        try buildStub.run()
        buildStub.waitUntilExit()
        let stubErrText = String(decoding: stubErr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        #expect(buildStub.terminationStatus == 0, "stub build failed: \(stubErrText)")

        let mainFile = tempDir.appending(path: "main.swift")
        try source.write(to: mainFile, atomically: true, encoding: .utf8)
        let binary = tempDir.appending(path: "prog")
        let buildProg = Process()
        buildProg.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        buildProg.arguments = [
            "swiftc", "-swift-version", "6",
            "-I", tempDir.path, "-L", tempDir.path, "-lCapabilities",
            mainFile.path, "-o", binary.path
        ]
        let progErr = Pipe()
        buildProg.standardError = progErr
        try buildProg.run()
        buildProg.waitUntilExit()
        let progErrText = String(decoding: progErr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        #expect(buildProg.terminationStatus == 0, "program build failed: \(progErrText)")

        func runBinary(env: [String: String]) throws -> String {
            let proc = Process()
            proc.executableURL = binary
            var fullEnv = ProcessInfo.processInfo.environment
            fullEnv.removeValue(forKey: "PAPER_PLANE_HOST_DATA_FIXTURE")
            fullEnv.removeValue(forKey: "PAPER_PLANE_HOST_FIXTURE")
            for (k, v) in env { fullEnv[k] = v }
            proc.environment = fullEnv
            let out = Pipe()
            proc.standardOutput = out
            try proc.run()
            proc.waitUntilExit()
            #expect(proc.terminationStatus == 0)
            return String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        }

        let swiftcGranted = try runBinary(env: [
            "PAPER_PLANE_HOST_DATA_FIXTURE": fixtureJSON,
            "PAPER_PLANE_HOST_FIXTURE": "allow"
        ])
        #expect(engineResult.output == swiftcGranted)

        let swiftcDenied = try runBinary(env: [:])
        #expect(deniedEngineResult.output == swiftcDenied)
    }

    @Test
    func rejectsMisusedHostAndHostDataCallsWithDiagnostics() {
        let missingTry = """
        import Capabilities
        await Host.copy("hi")
        """
        if case .rejected(let diagnostics) = compileProgram(source: missingTry) {
            #expect(diagnostics.first?.code == .unhandledError)
        } else {
            Issue.record("expected unhandledError for missing try")
        }

        let syncContext = """
        import Capabilities
        func sync() throws {
            try HostData.text("k")
        }
        """
        if case .rejected(let diagnostics) = compileProgram(source: syncContext) {
            #expect(diagnostics.first?.code == .asyncContext)
        } else {
            Issue.record("expected asyncContext for sync call")
        }

        let wrongArgs = """
        import Capabilities
        try! await Host.emit("onlyOne")
        """
        if case .rejected(let diagnostics) = compileProgram(source: wrongArgs) {
            #expect(diagnostics.first?.code == .wrongArguments)
        } else {
            Issue.record("expected wrongArguments for Host.emit with 1 arg")
        }
    }

    private func allStrings(in node: ViewNode) -> [String] {
        var out: [String] = []
        for arg in node.arguments {
            switch arg {
            case .string(let s)?: out.append(s)
            case .view(let child)?: out.append(contentsOf: allStrings(in: child))
            case .views(let list)?: list.forEach { out.append(contentsOf: allStrings(in: $0)) }
            default: break
            }
        }
        return out
    }

    private func firstButtonAction(in node: ViewNode) -> Int? {
        for arg in node.arguments {
            switch arg {
            case .action(let id)? where node.api != -42:
                return id
            case .view(let child)?:
                if let id = firstButtonAction(in: child) { return id }
            case .views(let list)?:
                for child in list {
                    if let id = firstButtonAction(in: child) { return id }
                }
            default:
                break
            }
        }
        return nil
    }

    private func findTaskAction(in node: ViewNode) -> Int? {
        if node.api == -42 {
            for arg in node.arguments {
                if case .action(let id)? = arg { return id }
            }
        }
        for arg in node.arguments {
            switch arg {
            case .view(let child)?:
                if let id = findTaskAction(in: child) { return id }
            case .views(let list)?:
                for child in list {
                    if let id = findTaskAction(in: child) { return id }
                }
            default:
                break
            }
        }
        return nil
    }
}
