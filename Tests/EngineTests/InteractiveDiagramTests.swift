import CoreGraphics
import Engine
import EngineBytecode
import Foundation
import Testing

@Suite
struct InteractiveDiagramTests {
    @Test
    @MainActor
    func dragGestureDeliversPayloadFieldsAndUpdatesState() async {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var summary = "idle"

            var body: some View {
                VStack {
                    Text(summary)
                    Rectangle()
                        .frame(width: 100, height: 100)
                        .gesture(
                            DragGesture(minimumDistance: 2)
                                .onChanged { value in
                                    summary = "move:\\(Int(value.location.x)),\\(Int(value.location.y))@\\(Int(value.translation.width)),\\(Int(value.translation.height))"
                                }
                                .onEnded { value in
                                    summary = "end:\\(Int(value.startLocation.x)),\\(Int(value.predictedEndLocation.x)),\\(Int(value.predictedEndTranslation.height))"
                                }
                        )
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected DragGesture program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let initial) = session.outcome,
              let dragNode = findNode(withAPI: dragGestureViewAPI, in: initial),
              case .action(let changedAction)? = dragNode.arguments[3],
              case .action(let endedAction)? = dragNode.arguments[4] else {
            Issue.record("expected drag gesture node with both actions")
            return
        }
        let movePayload = GesturePayload(
            locationX: 45,
            locationY: 60,
            startLocationX: 10,
            startLocationY: 20,
            translationWidth: 35,
            translationHeight: 40
        )
        _ = await session.handle([.gestureAction(action: changedAction, payload: movePayload)])
        if case .rendered(let moved) = session.outcome {
            #expect(allStrings(in: moved).contains("move:45,60@35,40"))
        } else {
            Issue.record("expected rendered view after move")
        }

        let endPayload = GesturePayload(
            locationX: 80,
            locationY: 90,
            startLocationX: 12,
            startLocationY: 22,
            translationWidth: 68,
            translationHeight: 68,
            predictedEndLocationX: 95,
            predictedEndLocationY: 105,
            predictedEndTranslationWidth: 83,
            predictedEndTranslationHeight: 83
        )
        _ = await session.handle([.gestureAction(action: endedAction, payload: endPayload)])
        if case .rendered(let ended) = session.outcome {
            #expect(allStrings(in: ended).contains("end:12,95,83"))
        } else {
            Issue.record("expected rendered view after end")
        }
        #expect(await session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test
    @MainActor
    func spatialTapGestureDeliversLocalPoint() async {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var tapped = "none"

            var body: some View {
                VStack {
                    Text(tapped)
                    Rectangle()
                        .frame(width: 80, height: 80)
                        .onTapGesture(coordinateSpace: .local) { location in
                            tapped = "\\(Int(location.x)),\\(Int(location.y))"
                        }
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected onTapGesture(coordinateSpace:) program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let initial) = session.outcome,
              let tapNode = findNode(withAPI: spatialTapGestureViewAPI, in: initial),
              case .action(let tapAction)? = tapNode.arguments[2] else {
            Issue.record("expected spatial tap node")
            return
        }
        _ = await session.handle([.gestureAction(action: tapAction, payload: GesturePayload(locationX: 33, locationY: 77))])
        if case .rendered(let after) = session.outcome {
            #expect(allStrings(in: after).contains("33,77"))
        } else {
            Issue.record("expected rendered view after spatial tap")
        }
        #expect(await session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test
    @MainActor
    func canvasRecordsDrawOpsCachesByFingerprintAndInvalidatesOnStateChange() async {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var radius = 10.0

            var body: some View {
                VStack {
                    Button("Grow") { radius = 25.0 }
                    Canvas { context, size in
                        let rect = CGRect(x: 0, y: 0, width: radius, height: size.height)
                        context.fill(Path(rect), with: .color(.blue))
                        var copy = context
                        copy.opacity = 0.5
                        copy.translateBy(x: 4, y: 6)
                        copy.stroke(Path(rect), with: .color(.red), lineWidth: 2)
                        context.draw(Text("Hi"), at: CGPoint(x: 5, y: 5))
                    }
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected Canvas program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let firstTree) = session.outcome,
              let canvasNode = findNode(withAPI: canvasViewAPI, in: firstTree),
              case .action(let canvasAction)? = canvasNode.arguments[0],
              case .int(let firstFingerprint)? = canvasNode.arguments[1] else {
            Issue.record("expected canvas node in tree")
            return
        }
        let size = CGSize(width: 100, height: 50)
        let firstDrawing = session.canvasDrawing(action: canvasAction, fingerprint: firstFingerprint, size: size)
        #expect(!firstDrawing.isEmpty)
        #expect(firstDrawing.nodes.count == 3)
        #expect(session.shapePathEvaluations == 1)

        let cachedDrawing = session.canvasDrawing(action: canvasAction, fingerprint: firstFingerprint, size: size)
        #expect(cachedDrawing == firstDrawing)
        #expect(session.shapePathEvaluations == 1)

        guard let buttonAction = firstButtonAction(in: firstTree) else {
            Issue.record("expected button action")
            return
        }
        _ = await session.handle([.action(buttonAction)])
        guard case .rendered(let secondTree) = session.outcome,
              let secondCanvas = findNode(withAPI: canvasViewAPI, in: secondTree),
              case .action(let secondAction)? = secondCanvas.arguments[0],
              case .int(let secondFingerprint)? = secondCanvas.arguments[1] else {
            Issue.record("expected updated canvas node")
            return
        }
        #expect(secondFingerprint != firstFingerprint)
        let secondDrawing = session.canvasDrawing(action: secondAction, fingerprint: secondFingerprint, size: size)
        #expect(secondDrawing != firstDrawing)
        #expect(session.shapePathEvaluations == 2)
        #expect(await session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test
    @MainActor
    func canvasTrapsOnInvalidNumbersAndRejectsImpureClosures() {
        let invalidNumberSource = """
        import SwiftUI

        struct ContentView: View {
            var body: some View {
                Canvas { context, _ in
                    context.translateBy(x: Double.nan, y: 0)
                    context.fill(Path(CGRect(x: 0, y: 0, width: 10, height: 10)), with: .color(.red))
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: invalidNumberSource) else {
            Issue.record("expected program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let tree) = session.outcome,
              let canvasNode = findNode(withAPI: canvasViewAPI, in: tree),
              case .action(let action)? = canvasNode.arguments[0],
              case .int(let fp)? = canvasNode.arguments[1] else {
            Issue.record("expected canvas node")
            return
        }
        let result = session.canvasDrawing(action: action, fingerprint: fp, size: CGSize(width: 50, height: 50))
        #expect(result.isEmpty)
        #expect(session.shapeFailure?.cause == .invalidPathNumber)
        _ = session.close()

        let renderedFile = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Conformance/Rendered/canvas-drawing-and-transforms.swift")
        if let src = try? String(contentsOf: renderedFile, encoding: .utf8),
           case .compiled(let renderedCompiled) = compileProgram(source: src) {
            let s = ProgramSession(renderedCompiled)
            if case .rendered(let t) = s.outcome,
               let cn = findNode(withAPI: canvasViewAPI, in: t),
               case .action(let a)? = cn.arguments[0],
               case .int(let f)? = cn.arguments[1] {
                let d = s.canvasDrawing(action: a, fingerprint: f, size: CGSize(width: 180, height: 140))
                #expect(!d.isEmpty, "drawing empty! failure=\(String(describing: s.shapeFailure))")
                #expect(d.nodes.count == 7, "nodes=\(d.nodes.count) cmds=\(d.commands.count) failure=\(String(describing: s.shapeFailure))")
            } else {
                Issue.record("no canvas node in rendered file")
            }
            _ = s.close()
        }

        let impurePrint = """
        import SwiftUI
        struct ContentView: View {
            var body: some View {
                Canvas { _, _ in
                    print("side effect")
                }
            }
        }
        """
        if case .rejected(let diagnostics) = compileProgram(source: impurePrint) {
            #expect(diagnostics.first?.code == .unsupportedSyntax)
        } else {
            Issue.record("expected print inside Canvas to be rejected")
        }
    }

    @Test
    @MainActor
    func chartDateSelectionBindingReadsAndWritesOptionalDate() async {
        let source = """
        import Charts
        import SwiftUI

        struct ContentView: View {
            @State private var selected: Date? = nil
            let day = Date(timeIntervalSince1970: 1_700_000_000)

            var body: some View {
                VStack {
                    let label = selected == nil ? "none" : "\\(Int(selected!.timeIntervalSince1970))"
                    Text(label)
                    Chart {
                        PointMark(x: .value("Day", day), y: .value("Count", 1))
                    }
                    .chartXSelection(value: $selected)
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected Date? chartXSelection program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let initial) = session.outcome,
              let selNode = findNode(withAPI: chartSelectionViewAPI, in: initial),
              let binding = selNode.optionalDoubleBinding(2) else {
            Issue.record("expected chartSelection node with optional binding")
            return
        }
        #expect(binding.value == nil)
        let targetDate = Date(timeIntervalSince1970: 1_700_086_400)
        _ = await session.handle([.write(binding.id, .optionalDoubleBinding(binding.id, targetDate.timeIntervalSinceReferenceDate))])
        if case .rendered(let updated) = session.outcome {
            #expect(allStrings(in: updated).contains("1700086400"))
        } else {
            Issue.record("expected rendered view after date selection write")
        }
        #expect(await session.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    private func findNode(withAPI api: Int, in node: ViewNode) -> ViewNode? {
        if node.api == api { return node }
        for arg in node.arguments {
            switch arg {
            case .view(let child)?:
                if let found = findNode(withAPI: api, in: child) { return found }
            case .views(let list)?:
                for child in list {
                    if let found = findNode(withAPI: api, in: child) { return found }
                }
            default:
                break
            }
        }
        return nil
    }

    private func firstButtonAction(in node: ViewNode) -> Int? {
        if node.api != canvasViewAPI && node.api != dragGestureViewAPI && node.api != spatialTapGestureViewAPI {
            for arg in node.arguments {
                if case .action(let id)? = arg { return id }
            }
        }
        for arg in node.arguments {
            switch arg {
            case .view(let child)?:
                if let found = firstButtonAction(in: child) { return found }
            case .views(let list)?:
                for child in list {
                    if let found = firstButtonAction(in: child) { return found }
                }
            default:
                break
            }
        }
        return nil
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
