import Engine
import EngineBytecode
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

@Test("Hostile custom shapes stop the program with a typed failure in bounded time", arguments: [
    (sharedHugeArrays, TrapReason.shapeInputTooLarge),
    (spikyShapes, TrapReason.pathTooLarge),
    (busyShapes, TrapReason.shapesTooSlow),
])
func hostileShapesStopInBoundedTime(source: String, reason: TrapReason) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "dui-shape-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let program = directory.appending(path: "program.swift")
    let image = directory.appending(path: "program.png")
    try source.write(to: program, atomically: true, encoding: .utf8)
    let start = ContinuousClock.now
    let output = try await ProcessRunner.run(executable: duiExecutable, arguments: ["render", program.path, image.path], timeout: 40)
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
