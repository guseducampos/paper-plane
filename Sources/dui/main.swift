import EngineSwiftUI
import ViewSnapshot
import Engine
import Foundation

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func report(_ diagnostics: [Diagnostic], file: String) {
    for diagnostic in diagnostics {
        let suggestion = diagnostic.alternative.map { " (\($0))" } ?? ""
        printError("\(file):\(diagnostic.line):\(diagnostic.column): \(diagnostic.code.rawValue): \(diagnostic.item)\(suggestion)")
    }
}

func readSource(_ path: String) -> String? {
    guard let source = try? String(contentsOfFile: path, encoding: .utf8) else {
        printError("cannot read \(path)")
        return nil
    }
    return source
}

func run(_ path: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    let result = runProgram(source: source)
    print(result.output, terminator: "")
    switch result.outcome {
    case .completed:
        return 0
    case .trapped(let trap):
        printError("\(path):\(trap.line): trap: \(trap.reason)")
        return 1
    case .rejected(let diagnostics):
        report(diagnostics, file: path)
        return 1
    }
}

func check(_ path: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    switch compileProgram(source: source) {
    case .compiled:
        return 0
    case .rejected(let diagnostics):
        report(diagnostics, file: path)
        return 1
    }
}

func milliseconds(since start: ContinuousClock.Instant) -> Double {
    let elapsed = start.duration(to: .now).components
    return Double(elapsed.seconds) * 1000 + Double(elapsed.attoseconds) / 1e15
}

func median(_ samples: [Double]) -> Double {
    samples.sorted()[samples.count / 2]
}

func firstAction(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let id = firstAction(in: child) { return id }
        case .views(let children)?:
            for child in children {
                if let id = firstAction(in: child) { return id }
            }
        default: break
        }
    }
    return nil
}

func benchmark(_ path: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    let lines = source.split(separator: "\n", omittingEmptySubsequences: false).count
    var compileSamples: [Double] = []
    var compiled: CompiledProgram?
    for _ in 0..<50 {
        let start = ContinuousClock.now
        let result = compileProgram(source: source)
        compileSamples.append(milliseconds(since: start))
        if case .compiled(let program) = result {
            compiled = program
        } else if case .rejected(let diagnostics) = result {
            report(diagnostics, file: path)
            return 1
        }
    }
    var runSamples: [Double] = []
    if let compiled {
        for _ in 0..<5 {
            let start = ContinuousClock.now
            _ = execute(compiled)
            runSamples.append(milliseconds(since: start))
        }
    }
    var viewSamples: [Double] = []
    var rebuildSamples: [Double] = []
    if let compiled, compiled.hasRootView {
        for _ in 0..<5 {
            let start = ContinuousClock.now
            guard case .rendered = evaluateRootView(compiled).outcome else { break }
            viewSamples.append(milliseconds(since: start))
        }
        let session = ProgramSession(compiled)
        for _ in 0..<5 {
            guard case .rendered(let node) = session.outcome, let action = firstAction(in: node) else { break }
            let start = ContinuousClock.now
            session.perform(action: action)
            rebuildSamples.append(milliseconds(since: start))
        }
        _ = session.close()
    }
    var viewText = viewSamples.isEmpty ? "" : ", view median \(median(viewSamples)) ms"
    viewText += rebuildSamples.isEmpty ? "" : ", rebuild median \(median(rebuildSamples)) ms"
    print("\(lines) lines: compile median \(median(compileSamples)) ms, run median \(median(runSamples)) ms\(viewText)")
    return 0
}

@MainActor
func render(_ path: String, to imagePath: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        return check(path)
    }
    let result = evaluateRootView(compiled)
    print(result.output, terminator: "")
    switch result.outcome {
    case .rendered(let node):
        guard writeSnapshot(of: InterpretedView(node: node), toPath: imagePath) else {
            printError("no image for \(imagePath): the view is too large or the file cannot be written")
            return 1
        }
        return 0
    case .noRootView:
        printError("\(path) has no struct ContentView: View")
        return 1
    case .trapped(let trap):
        printError("\(path):\(trap.line): trap: \(trap.reason)")
        return 1
    }
}

let arguments = CommandLine.arguments
if arguments.count == 4, arguments[1] == "render" {
    exit(MainActor.assumeIsolated { render(arguments[2], to: arguments[3]) })
}
guard arguments.count == 3 else {
    printError("usage: dui run|check|bench <file.swift>, or dui render <file.swift> <image.png>")
    exit(2)
}

switch arguments[1] {
case "run":
    exit(run(arguments[2]))
case "check":
    exit(check(arguments[2]))
case "bench":
    exit(benchmark(arguments[2]))
default:
    printError("unknown command \(arguments[1])")
    exit(2)
}
