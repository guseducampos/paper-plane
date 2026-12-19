import Engine
import EngineBytecode
import EngineHarness
import EngineVM
import EngineSwiftUI
import ViewSnapshot
import Foundation
import Testing

private let sharedHugeArrays = """
import SwiftUI

struct Bars: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: 0, y: 0, width: rect.width, height: values.isEmpty ? 0 : rect.height))
    }
}

struct ContentView: View {
    @State private var values = Array(repeating: 1.0, count: 2_000_000)

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<2000) { _ in
                Bars(values: values).fill(.red)
            }
        }
    }
}
"""

private let spikyShapes = """
import SwiftUI

struct Spiky: Shape {
    var seed: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(Array(repeating: CGPoint(x: seed, y: rect.midY), count: 39_999))
        return path
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<300) { index in
                Spiky(seed: Double(index)).stroke(.red)
            }
        }
    }
}
"""

private let busyShapes = """
import SwiftUI

struct Busy: Shape {
    var seed: Double

    func path(in rect: CGRect) -> Path {
        var total = seed
        for step in 0..<40_000 {
            total += Double(step % 3)
        }
        return Path(CGRect(x: 0, y: 0, width: min(total, rect.width), height: rect.height))
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<400) { index in
                Busy(seed: Double(index)).fill(.red)
            }
        }
    }
}
"""

private let formattingShapes = """
import SwiftUI

struct Labeled: Shape {
    var seed: Double

    func path(in rect: CGRect) -> Path {
        var width = 0
        for _ in 0..<200 {
            width += seed.formatted(.number.precision(.fractionLength(10_000))).count
        }
        return Path(CGRect(x: 0, y: 0, width: min(Double(width), rect.width), height: rect.height))
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<400) { index in
                Labeled(seed: Double(index)).fill(.red)
            }
        }
    }
}
"""

@Test("Hostile custom shapes stop the program with a typed failure in bounded time", arguments: [
    (sharedHugeArrays, TrapReason.shapeInputTooLarge),
    (spikyShapes, TrapReason.pathTooLarge),
    (busyShapes, TrapReason.shapesTooSlow),
    (formattingShapes, TrapReason.stepLimitExceeded),
])
func hostileShapesStopInBoundedTime(source: String, reason: TrapReason) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "paperplane-shape-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let program = directory.appending(path: "program.swift")
    let image = directory.appending(path: "program.png")
    try source.write(to: program, atomically: true, encoding: .utf8)
    let start = ContinuousClock.now
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["render", program.path, image.path], timeout: 40)
    #expect(ContinuousClock.now - start < .seconds(20))
    #expect(output.exit == .exited(1), "\(output.exit) \(output.stderrText)")
    #expect(output.stderrText.contains(reason.message), "\(output.stderrText)")
}

private let trappingShape = """
import SwiftUI

struct Broken: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: 0, y: 0, width: values[3], height: rect.height))
    }
}

struct ContentView: View {
    var body: some View {
        Broken(values: [1]).fill(.red)
    }
}
"""

@MainActor
@Test("A trap in a shape's path(in:) shows the program's failure notice")
func aTrapInAShapeReachesTheModel() async throws {
    guard case .compiled(let compiled) = compileProgram(source: trappingShape) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("no view")
        return
    }
    let model = ProgramModel(
        node: node,
        handle: { _ in nil },
        failure: { session.failure },
        drawShape: { session.shapePath(action: $0, fingerprint: $1, in: $2) }
    )
    _ = snapshotPNG(of: ProgramView(model: model))
    let deadline = ContinuousClock.now + .seconds(5)
    while model.failure == nil, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect(model.failure?.reason == .indexOutOfRange)
}

private let heavyShapeInAReader = """
import SwiftUI

struct Heavy: Shape {
    func path(in rect: CGRect) -> Path {
        var total = 0.0
        for index in 0..<190_000 {
            total += Double(index % 3)
        }
        return Path(CGRect(x: 0, y: 0, width: rect.width, height: total > 0 ? rect.height : 0))
    }
}

struct ContentView: View {
    var body: some View {
        GeometryReader { proxy in
            Heavy().fill(.red).frame(width: proxy.size.width / 2)
        }
        .frame(width: 100, height: 40)
    }
}
"""

private func firstNode(api: Int, in node: ViewNode) -> ViewNode? {
    if node.api == api { return node }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?:
            if let found = firstNode(api: api, in: child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = firstNode(api: api, in: child) { return found }
            }
        default:
            break
        }
    }
    return nil
}

private let customShapeNodeAPI = -64

@MainActor
@Test("Each settling draw of a snapshot gets its own shape budget")
func settlingDrawsEachGetTheirOwnShapeBudget() throws {
    guard case .compiled(let compiled) = compileProgram(source: heavyShapeInAReader) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    var draws = 0
    var shapeDraws = 0
    _ = drawSettled(session) { node, report, _ in
        draws += 1
        if let shape = firstNode(api: customShapeNodeAPI, in: node) {
            shapeDraws += 1
            for width in 1...9 {
                let rect = CGRect(x: 0, y: 0, width: Double(draws * 10 + width), height: 10)
                _ = session.shapePath(action: shape.action(0), fingerprint: shape.int(1) ?? 0, in: rect)
            }
        }
        guard draws < 4, let reader = firstNode(api: geometryReaderViewAPI, in: node) else { return }
        if let width = reader.doubleBinding(0) { report(width.id, .double(Double(100 + draws))) }
        if let measured = reader.boolBinding(2), !measured.value { report(measured.id, .bool(true)) }
    }
    #expect(shapeDraws >= 3)
    #expect(session.shapeFailure == nil, "\(String(describing: session.shapeFailure))")
}
