import CoreGraphics
import Engine
import EngineSwiftUI
import SwiftUI
import Testing
import ViewSnapshot

@Suite
struct StreamingAndCardTests {
    @Test
    func streamsTokenByTokenAndEmitsReadyProgramWhenContentViewCompletes() {
        let fullSource = """
        import SwiftUI

        struct MetricBadge: View {
            let title: String
            let value: Int

            var body: some View {
                HStack {
                    Text(title)
                    Text("\\(value)")
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                VStack {
                    MetricBadge(title: "Score", value: 42)
                }
            }
        }

        func trailingHelper() -> Int { 7 }
        """

        let compiler = StreamingCompiler()
        var sawProgressNames: [String] = []
        var readyCount = 0
        var readyBeforeEnd = false
        var chunkCount = 0

        let stepSize = 18
        var cursor = fullSource.startIndex
        while cursor < fullSource.endIndex {
            let next = fullSource.index(cursor, offsetBy: stepSize, limitedBy: fullSource.endIndex) ?? fullSource.endIndex
            let chunk = String(fullSource[cursor..<next])
            let isLastChunk = next == fullSource.endIndex
            cursor = next
            chunkCount += 1

            switch compiler.append(chunk) {
            case .unchanged:
                break
            case .progress(let progress):
                sawProgressNames = progress.declaredNames
            case .ready(let program, let progress):
                readyCount += 1
                if !isLastChunk {
                    readyBeforeEnd = true
                }
                #expect(progress.declaredNames.contains("ContentView"))
                let evaluated = evaluateRootView(program)
                if case .rendered(let node) = evaluated.outcome {
                    #expect(allStrings(in: node).contains("Score"))
                } else {
                    Issue.record("expected streamed program to render")
                }
            case .failed(let diagnostics):
                Issue.record("unexpected failure: \(diagnostics)")
            }
        }

        #expect(chunkCount > 10)
        #expect(sawProgressNames.contains("MetricBadge"))
        #expect(readyCount >= 1)
        #expect(readyBeforeEnd)

        guard case .compiled(let finalProgram) = compiler.finish(),
              case .compiled(let directProgram) = compileProgram(source: fullSource) else {
            Issue.record("expected finish() and compileProgram() to succeed")
            return
        }
        if case .rendered(let streamedNode) = evaluateRootView(finalProgram).outcome,
           case .rendered(let directNode) = evaluateRootView(directProgram).outcome {
            #expect(allStrings(in: streamedNode) == allStrings(in: directNode))
        } else {
            Issue.record("expected both final views to render")
        }
    }

    @Test
    func streamsAgainstPreloadedMultiFileLibraries() {
        let library = SourceFile(
            name: "DesignKit.swift",
            content: """
            import SwiftUI

            struct Pill: View {
                let text: String
                var body: some View { Text(text).padding(4) }
            }
            """,
            isLibrary: true
        )
        let entry = """
        import SwiftUI

        struct ContentView: View {
            var body: some View {
                Pill(text: "Streamed")
            }
        }
        """

        let compiler = StreamingCompiler(libraries: [library])
        var becameReady = false
        for line in entry.split(separator: "\n", omittingEmptySubsequences: false) {
            if case .ready(let program, _) = compiler.append(String(line) + "\n") {
                becameReady = true
                if case .rendered(let node) = evaluateRootView(program).outcome {
                    #expect(allStrings(in: node).contains("Streamed"))
                } else {
                    Issue.record("expected library-backed streamed view to render")
                }
            }
        }
        #expect(becameReady)
        guard case .compiled = compiler.finish() else {
            Issue.record("expected finish() to succeed with libraries")
            return
        }
    }

    @Test
    func reportsEarlyDiagnosticsAndSupportsReset() {
        let broken = """
        import SwiftUI

        func broken() -> Int {
            return "not an int"
        }

        """
        let compiler = StreamingCompiler()
        var sawDiagnostic = false
        switch compiler.append(broken) {
        case .progress(let progress):
            sawDiagnostic = !progress.diagnostics.isEmpty
        default:
            break
        }
        #expect(sawDiagnostic)

        compiler.reset()
        #expect(compiler.source.isEmpty)
        #expect(compiler.latestProgram == nil)
        let valid = """
        import SwiftUI
        struct ContentView: View {
            var body: some View { Text("Recovered") }
        }
        """
        if case .ready = compiler.append(valid) {
        } else {
            Issue.record("expected recovered stream to compile")
        }
    }

    @Test
    func rejectsOversizedStreamWithoutCrashing() {
        let compiler = StreamingCompiler()
        let oversized = String(repeating: " ", count: (1 << 20) + 1)
        if case .failed(let diagnostics) = compiler.append(oversized) {
            #expect(diagnostics.first?.code == .unsupportedSyntax)
        } else {
            Issue.record("expected oversized stream to fail")
        }
    }

    @Test
    @MainActor
    func inlineCardSizingRendersNavigationAndNarrowSheetsCleanly() {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var open = true

            var body: some View {
                NavigationStack {
                    VStack(alignment: .leading) {
                        Text("Card Body")
                    }
                    .navigationTitle("Inline Card")
                    .sheet(isPresented: $open) {
                        Text("A long explanation inside a contained sheet that should wrap cleanly inside a narrow inline card")
                            .padding()
                    }
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected inline card program to compile")
            return
        }
        let session = ProgramSession(compiled, chrome: .contained)
        guard case .rendered(let node) = session.outcome else {
            Issue.record("expected rendered view")
            return
        }
        let cardSize = CGSize(width: 280, height: 240)
        let inlineSnapshot = snapshotPNG(
            of: InterpretedView(node: node, cardSizing: .inlineCard).background(Color.white),
            inFixedSize: cardSize
        )
        let blankSnapshot = snapshotPNG(of: Color.white, inFixedSize: cardSize)
        #expect(inlineSnapshot != nil)
        #expect(inlineSnapshot != blankSnapshot)

        let model = ProgramModel(node: node, updates: session.updates)
        let viewSnapshot = snapshotPNG(
            of: ProgramView(model: model, cardSizing: .inlineCard).background(Color.white),
            inFixedSize: cardSize
        )
        #expect(viewSnapshot != nil)
        #expect(viewSnapshot != blankSnapshot)
        _ = session.close()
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
}
