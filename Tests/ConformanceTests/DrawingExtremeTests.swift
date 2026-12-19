import Foundation
import Testing

let extremeDrawings: [String] = [
    "Path(roundedRect: CGRect(x: 0, y: 0, width: 10, height: 10), cornerRadius: 500).fill(.red)",
    "Path(roundedRect: CGRect(x: 0, y: 0, width: 10, height: 40), cornerSize: CGSize(width: 900, height: 900)).stroke(.red)",
    "RoundedRectangle(cornerRadius: 1e9).fill(.red)",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 0, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false) }.stroke(.red, lineWidth: 4)",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: -30, startAngle: .degrees(0), endAngle: .degrees(270), clockwise: true) }.stroke(.red, lineWidth: 4)",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 30, startAngle: .degrees(45), endAngle: .degrees(45), clockwise: false) }.stroke(.red, lineWidth: 4)",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 30, startAngle: .degrees(-1e9), endAngle: .degrees(1e9), clockwise: true) }.stroke(.red, lineWidth: 4)",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 1e9, startAngle: .radians(0), endAngle: .radians(1e9), clockwise: false) }.stroke(.red, lineWidth: 4)",
    "Path { $0.addLines([]) }.stroke(.red)",
    "Path { $0.addLines([CGPoint(x: 5, y: 5)]) }.stroke(.red)",
    "Path { $0.closeSubpath(); $0.addLine(to: CGPoint(x: 40, y: 40)); $0.closeSubpath(); $0.closeSubpath() }.stroke(.red)",
    "Path { $0.move(to: CGPoint(x: 20, y: 20)); $0.addCurve(to: CGPoint(x: 20, y: 20), control1: CGPoint(x: 20, y: 20), control2: CGPoint(x: 20, y: 20)); $0.addQuadCurve(to: CGPoint(x: 20, y: 20), control: CGPoint(x: 20, y: 20)) }.stroke(.red, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .miter))",
    "Path { $0.addEllipse(in: CGRect(x: 0, y: 0, width: 1e9, height: -1e9)); $0.addRect(CGRect(x: -1e9, y: -1e9, width: 1e9, height: 1e9)) }.fill(.red)",
    "Circle().stroke(.red, lineWidth: 0)",
    "Circle().stroke(.red, lineWidth: -5)",
    "Circle().stroke(.red, lineWidth: 1e9)",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, lineJoin: .miter, miterLimit: 0))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, lineJoin: .miter, miterLimit: -4))",
    "Path { $0.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 90, y: 1), CGPoint(x: 0, y: 2)]) }.stroke(.red, style: StrokeStyle(lineWidth: 8, lineJoin: .miter, miterLimit: 1e9))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [0]))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [0, 0, 0]))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [-4, 2, -1]))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: Array(repeating: 1, count: 256)))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [1e-9]))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [1e-9, 1e-9]))",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 1e9, startAngle: .degrees(0), endAngle: .degrees(359), clockwise: false) }.stroke(.red, style: StrokeStyle(lineWidth: 2, dash: [1e-9]))",
    "Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 1e9, startAngle: .degrees(0), endAngle: .degrees(359), clockwise: false) }.stroke(.red, style: StrokeStyle(lineWidth: 2, dash: [1e-9, 1e-9], dashPhase: 1e9))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [4, 2], dashPhase: 1e9))",
    "Circle().stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [4, 2], dashPhase: -1e9))",
    "Circle().trim(from: -1, to: 2).stroke(.red, lineWidth: 3)",
    "Circle().trim(from: 0.8, to: 0.2).stroke(.red, lineWidth: 3)",
    "Circle().trim(from: 1e9, to: -1e9).stroke(.red, style: StrokeStyle(lineWidth: 3, dash: [1e-9]))",
    "Wild().stroke(.red, style: StrokeStyle(lineWidth: 2, dash: [1e-9, 1e-9]))",
    "Wild().trim(from: 0.9, to: 0.1).fill(.red)",
]

private let wildShape = """
struct Wild: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.closeSubpath()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: 1e9, startAngle: .degrees(-1e9), endAngle: .degrees(1e9), clockwise: true)
        path.addRoundedRect(in: rect, cornerSize: CGSize(width: 1e9, height: -1e9))
        path.addLines([])
        path.addCurve(to: .zero, control1: .zero, control2: .zero)
        return path
    }
}
"""

private func extremeDrawingProgram(_ expression: String) -> String {
    """
    import SwiftUI

    \(wildShape)

    struct ContentView: View {
        var body: some View {
            \(expression)
                .frame(width: 100, height: 100)
        }
    }
    """
}

@Test("Drawing with extreme values finishes in a separate process", arguments: extremeDrawings)
func extremeDrawingFinishesInAChildProcess(expression: String) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "paperplane-draw-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let program = directory.appending(path: "program.swift")
    let image = directory.appending(path: "program.png")
    try extremeDrawingProgram(expression).write(to: program, atomically: true, encoding: .utf8)
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["render", program.path, image.path], timeout: 60)
    #expect(output.exit == .exited(0), "\(expression): \(output.exit) \(output.stderrText)")
    #expect(FileManager.default.fileExists(atPath: image.path), "\(expression) drew no image")
}
