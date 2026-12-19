import Engine
import EngineSwiftUI
import Foundation
import Testing

@Suite
struct MultiFileTests {
    @Test
    func compilesSharedDesignSystemLibraryAndPrototypeWithPrivateIsolation() {
        let style = SourceFile(
            name: "DefaultStyle.swift",
            content: """
            import SwiftUI

            private let prefix = "STYLE"
            private struct Helper {
                let tag: String
            }
            private func formatTag(_ value: String) -> String {
                "\\(prefix):\\(Helper(tag: value).tag)"
            }

            public let defaultPadding = 12.0

            struct UICard<Content: View>: View {
                let title: String
                @ViewBuilder let content: () -> Content

                var body: some View {
                    VStack(alignment: .leading) {
                        Text(formatTag(title))
                        content()
                    }
                    .padding(defaultPadding)
                }
            }

            #Preview {
                UICard(title: "Preview") {
                    Text("Ignored")
                }
            }
            """,
            isLibrary: true
        )
        let prototype = SourceFile(
            name: "Prototype.swift",
            content: """
            import SwiftUI

            private let prefix = "PROTO"
            private struct Helper {
                let count: Int
            }
            private func formatTag(_ value: Int) -> String {
                "\\(prefix):\\(Helper(count: value).count)"
            }

            struct ContentView: View {
                @State private var taps = 1

                var body: some View {
                    UICard(title: "Summary") {
                        Text(formatTag(taps))
                        Button("Bump") { taps += 1 }
                    }
                }
            }
            """
        )

        guard case .compiled(let compiled) = compileProgram(files: [style, prototype]) else {
            if case .rejected(let diagnostics) = compileProgram(files: [style, prototype]) {
                Issue.record("expected multi-file program to compile, got: \(diagnostics)")
            } else {
                Issue.record("expected multi-file program to compile")
            }
            return
        }
        #expect(compiled.hasRootView)
        let session = ProgramSession(compiled)
        guard case .rendered(let first) = session.outcome else {
            Issue.record("expected rendered view")
            return
        }
        let firstTexts = collectStrings(in: first)
        #expect(firstTexts.contains("STYLE:Summary"))
        #expect(firstTexts.contains("PROTO:1"))

        if let action = firstAction(in: first) {
            session.perform(action: action)
        }
        guard case .rendered(let second) = session.outcome else {
            Issue.record("expected rendered view after tap")
            return
        }
        let secondTexts = collectStrings(in: second)
        #expect(secondTexts.contains("PROTO:2"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test
    func reportsPerFileLineAndColumnForParseResolveAndRuntimeTraps() {
        let lib = SourceFile(
            name: "Library.swift",
            content: """
            func safeDivide(_ a: Int, by b: Int) -> Int {
                a / b
            }
            """,
            isLibrary: true
        )
        let entry = SourceFile(
            name: "Entry.swift",
            content: """
            let first = safeDivide(10, by: 2)
            print(first)
            let boom = safeDivide(10, by: 0)
            print(boom)
            """
        )
        let runResult = runProgram(files: [lib, entry])
        #expect(runResult.output == "5\n")
        if case .trapped(let trap) = runResult.outcome {
            #expect(trap.file == "Library.swift")
            #expect(trap.line == 2)
        } else {
            Issue.record("expected runtime trap in Library.swift")
        }

        let badEntry = SourceFile(
            name: "BadEntry.swift",
            content: """
            let ok = 1
            let bad: Int = "oops"
            """
        )
        if case .rejected(let diagnostics) = compileProgram(files: [lib, badEntry]) {
            #expect(diagnostics.first?.file == "BadEntry.swift")
            #expect(diagnostics.first?.line == 2)
            #expect(diagnostics.first?.code == .typeMismatch)
        } else {
            Issue.record("expected type mismatch in BadEntry.swift")
        }

        let badLib = SourceFile(
            name: "BadLib.swift",
            content: """
            let x = 1
            func broken( {
            """,
            isLibrary: true
        )
        if case .rejected(let diagnostics) = compileProgram(files: [badLib, entry]) {
            #expect(diagnostics.first?.file == "BadLib.swift")
            #expect(diagnostics.first?.line == 2)
            #expect(diagnostics.first?.code == .syntaxError)
        } else {
            Issue.record("expected syntax error in BadLib.swift")
        }
    }

    @Test
    func enforcesCrossFilePrivateAndFileprivateAccess() {
        let lib = SourceFile(
            name: "Theme.swift",
            content: """
            private let secretNumber = 42
            private func secretFunc() -> Int { 7 }
            private struct SecretBox {
                let value: Int
            }
            struct PublicBox {
                private let hidden = 1
                fileprivate let semiHidden = 2
                let visible = 3
                fileprivate func localHelper() -> Int { hidden + semiHidden }
                func readAll() -> Int { localHelper() + visible }
            }
            """,
            isLibrary: true
        )

        let okEntry = SourceFile(
            name: "Ok.swift",
            content: """
            let box = PublicBox()
            print(box.readAll(), box.visible)
            """
        )
        let okRun = runProgram(files: [lib, okEntry])
        #expect(okRun.output == "6 3\n")
        if case .completed = okRun.outcome {} else {
            Issue.record("expected Ok.swift to complete")
        }

        let cases: [(String, String)] = [
            ("ReadSecretVar.swift", "print(secretNumber)"),
            ("CallSecretFunc.swift", "print(secretFunc())"),
            ("UseSecretType.swift", "let x = SecretBox(value: 1)\nprint(x.value)"),
            ("ReadFileprivateField.swift", "let box = PublicBox()\nprint(box.semiHidden)"),
            ("CallFileprivateMethod.swift", "let box = PublicBox()\nprint(box.localHelper())"),
            ("ExtensionPrivateLeak.swift", "extension PublicBox { func leak() -> Int { hidden } }\nprint(PublicBox().leak())"),
        ]
        for (name, source) in cases {
            let entry = SourceFile(name: name, content: source)
            if case .rejected(let diagnostics) = compileProgram(files: [lib, entry]) {
                #expect(!diagnostics.isEmpty, "expected diagnostic for \(name)")
                #expect(diagnostics.allSatisfy { $0.file == name })
            } else {
                Issue.record("expected \(name) to be rejected")
            }
        }
    }

    @Test
    func enforcesLibraryFileRulesAndPerFileImports() {
        let execInLib = SourceFile(
            name: "BadLib.swift",
            content: """
            print("not allowed")
            """,
            isLibrary: true
        )
        let entry = SourceFile(name: "Main.swift", content: "print(1)")
        if case .rejected(let diagnostics) = compileProgram(files: [execInLib, entry]) {
            #expect(diagnostics.first?.file == "BadLib.swift")
            #expect(diagnostics.first?.code == .unsupportedSyntax)
        } else {
            Issue.record("expected top-level expression in library file to be rejected")
        }

        let previewInEntry = SourceFile(
            name: "Entry.swift",
            content: """
            import SwiftUI
            struct ContentView: View { var body: some View { Text("Hi") } }
            #Preview { ContentView() }
            """
        )
        if case .rejected = compileProgram(files: [previewInEntry]) {} else {
            Issue.record("expected #Preview in non-library entry file to be rejected")
        }

        let swiftUILib = SourceFile(
            name: "Style.swift",
            content: """
            import SwiftUI
            import Charts
            struct MiniChart: View {
                var body: some View {
                    Chart { BarMark(x: .value("A", "x"), y: .value("B", 1)) }
                }
            }
            """,
            isLibrary: true
        )
        let missingChartsEntry = SourceFile(
            name: "NoCharts.swift",
            content: """
            import SwiftUI
            struct ContentView: View {
                var body: some View {
                    Chart { BarMark(x: .value("A", "x"), y: .value("B", 1)) }
                }
            }
            """
        )
        if case .rejected(let diagnostics) = compileProgram(files: [swiftUILib, missingChartsEntry]) {
            #expect(diagnostics.first?.file == "NoCharts.swift")
        } else {
            Issue.record("expected NoCharts.swift to fail without import Charts")
        }
    }

    @Test
    func rejectsEmptyAndOversizedFileLists() {
        if case .rejected(let diagnostics) = compileProgram(files: []) {
            #expect(diagnostics.first?.code == .syntaxError)
        } else {
            Issue.record("expected empty file list to be rejected")
        }
        let tooMany = (0..<513).map { SourceFile(name: "F\($0).swift", content: "let x\($0) = \($0)", isLibrary: true) }
        if case .rejected(let diagnostics) = compileProgram(files: tooMany) {
            #expect(diagnostics.first?.code == .unsupportedSyntax)
        } else {
            Issue.record("expected >512 files to be rejected")
        }
    }

    @Test
    func matchesSwiftcOutputOnMultiFileProgram() throws {
        let lib = SourceFile(
            name: "MathStyle.swift",
            content: """
            private let bonus = 10
            private func scale(_ value: Int) -> Int { value * 2 }

            struct Summary {
                let label: String
                let score: Int
                fileprivate var adjusted: Int { score + bonus }
                func describe() -> String {
                    "\\(label):\\(scale(adjusted))"
                }
            }
            """,
            isLibrary: true
        )
        let main = SourceFile(
            name: "main.swift",
            content: """
            private let bonus = 100
            private func scale(_ value: Int) -> Int { value + bonus }

            let summary = Summary(label: "Q4", score: 5)
            print(summary.describe(), scale(7))
            """
        )
        let engineResult = runProgram(files: [lib, main])
        guard case .completed = engineResult.outcome else {
            Issue.record("engine failed: \(engineResult.outcome)")
            return
        }

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("paperplane-multifile-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let libURL = directory.appendingPathComponent(lib.name)
        let mainURL = directory.appendingPathComponent(main.name)
        let binaryURL = directory.appendingPathComponent("prog")
        try lib.content.write(to: libURL, atomically: true, encoding: .utf8)
        try main.content.write(to: mainURL, atomically: true, encoding: .utf8)

        let compileProcess = Process()
        compileProcess.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        compileProcess.arguments = ["swiftc", libURL.path, mainURL.path, "-o", binaryURL.path]
        try compileProcess.run()
        compileProcess.waitUntilExit()
        #expect(compileProcess.terminationStatus == 0)

        let runProcess = Process()
        let pipe = Pipe()
        runProcess.executableURL = binaryURL
        runProcess.standardOutput = pipe
        try runProcess.run()
        runProcess.waitUntilExit()
        #expect(runProcess.terminationStatus == 0)
        let swiftcOutput = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        #expect(engineResult.output == swiftcOutput)
        #expect(engineResult.output == "Q4:30 107\n")
    }

    private func collectStrings(in node: ViewNode) -> [String] {
        var found: [String] = []
        for argument in node.arguments {
            switch argument {
            case .string(let text)?:
                found.append(text)
            case .view(let child)?:
                found.append(contentsOf: collectStrings(in: child))
            case .views(let children)?:
                for child in children {
                    found.append(contentsOf: collectStrings(in: child))
                }
            default:
                break
            }
        }
        return found
    }

    @Test func protocolDeclaredInLibraryWorksAcrossMultipleFiles() {
        let protoFile = SourceFile(
            name: "Protocol.swift",
            content: """
            protocol Pricer {
                var label: String { get }
                func price(_ x: Int) -> Int
            }
            """,
            isLibrary: true
        )
        let extFile = SourceFile(
            name: "ProtocolExt.swift",
            content: """
            extension Pricer {
                func describe(_ x: Int) -> String {
                    "\\(label):\\(price(x))"
                }
            }
            """,
            isLibrary: true
        )
        let entryFile = SourceFile(
            name: "Main.swift",
            content: """
            struct FlatPricer: Pricer {
                let label = "flat"
                func price(_ x: Int) -> Int { x + 5 }
            }
            struct DoublePricer: Pricer {
                let label = "double"
                func price(_ x: Int) -> Int { x * 2 }
            }
            let items: [any Pricer] = [FlatPricer(), DoublePricer()]
            for item in items {
                print(item.describe(10))
            }
            """
        )

        let result = runProgram(files: [protoFile, extFile, entryFile])
        guard case .completed = result.outcome else {
            Issue.record("expected multi-file protocol program to finish cleanly, got \(result.outcome)")
            return
        }
        #expect(result.output == "flat:15\ndouble:20\n")
    }

    private func firstAction(in node: ViewNode) -> Int? {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?:
                return id
            case .view(let child)?:
                if let id = firstAction(in: child) { return id }
            case .views(let children)?:
                for child in children {
                    if let id = firstAction(in: child) { return id }
                }
            default:
                break
            }
        }
        return nil
    }
}
