import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private let datePickerAPI = -41

private func datePickers(in root: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == datePickerAPI { found.append(node) }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private let compactPickerProgram = """
import SwiftUI

struct ContentView: View {
    @State private var due = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        VStack {
            DatePicker("Due", selection: $due, displayedComponents: .date)
                .datePickerStyle(.compact)
            Text(due.formatted(.iso8601))
        }
        .padding()
        .frame(width: 320, height: 160)
        .onChange(of: due) { print("due \\(due.timeIntervalSince1970)") }
    }
}
"""

@MainActor
func checkDatePickerStaysInsideTheProgram() async throws {
    for style in ["", ".datePickerStyle(.automatic)", ".datePickerStyle(.compact)", ".datePickerStyle(.field)", ".datePickerStyle(.stepperField)", ".datePickerStyle(.graphical)"] {
        let source = compactPickerProgram.replacingOccurrences(of: ".datePickerStyle(.compact)", with: style)
        guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else {
            Issue.record("engine did not produce a view for \(style)")
            continue
        }
        #expect(await live.waitUntilIdle())
        let root = try #require(live.model.node)
        let binding = try #require(datePickers(in: root).first?.doubleBinding(1))
        let frame = try #require(live.frame(ofControl: binding.id, isAction: false))
        for x in stride(from: frame.minX + 10, to: frame.maxX, by: 30) {
            live.click(at: CGPoint(x: x, y: frame.midY))
            #expect(await live.waitUntilIdle())
        }
        #expect(!live.windowHasSheet, "\(style) attached a sheet")
        #expect(live.childWindowClassNames.allSatisfy { $0 == "_NSDatePickerOverlayPanel" }, "\(style) opened \(live.childWindowClassNames)")
        let bounds = live.contentBounds
        live.click(at: CGPoint(x: bounds.minX + 4, y: bounds.maxY - 4))
        #expect(await live.waitUntilIdle())
        #expect(live.childWindowClassNames.isEmpty, "\(style) left \(live.childWindowClassNames) open after a click outside it")
        #expect(live.windowTitle.isEmpty && !live.windowHasToolbar)
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
    guard case .compiled(let compiled) = compileProgram(source: compactPickerProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let root = try #require(live.model.node)
    let picker = try #require(datePickers(in: root).first)
    let binding = try #require(picker.doubleBinding(1))
    #expect(binding.value == Date(timeIntervalSince1970: 1_700_000_000).timeIntervalSinceReferenceDate)
    let frame = try #require(live.frame(ofControl: binding.id, isAction: false))
    live.click(at: CGPoint(x: frame.maxX - 30, y: frame.midY))
    #expect(await live.waitUntilIdle())
    #expect(live.windowTitle.isEmpty)
    #expect(!live.windowHasToolbar)
    #expect(live.model.node.map { datePickers(in: $0).count } == 1)
    let later = Date(timeIntervalSince1970: 1_700_086_400).timeIntervalSinceReferenceDate
    guard case .rendered(let written) = await live.session.handle([.write(binding.id, .double(later))]) else {
        Issue.record("the write did not render")
        return
    }
    #expect(datePickers(in: written).first?.doubleBinding(1)?.value == later)
    #expect(texts(in: written).contains("2023-11-15T22:13:20Z"))
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let liveDateTextProgram = """
import SwiftUI

struct ContentView: View {
    let started = Date()

    var body: some View {
        VStack {
            Text(started, style: .timer)
            Text(started, style: .relative)
            Text(started, style: .offset)
        }
        .padding()
        .frame(width: 240, height: 120)
    }
}
"""

private let liveInterpolatedDateTextProgram = """
import SwiftUI

struct ContentView: View {
    let started = Date()

    var body: some View {
        VStack {
            Text("Running \\(started, style: .timer)")
            Button("Since \\(started, style: .relative)") {}
            Label("Offset \\(started, style: .offset)", systemImage: "clock")
        }
        .padding()
        .frame(width: 240, height: 120)
    }
}
"""

@MainActor
func checkLiveDateTextsTickWithoutBlockingTheMainThread() async throws {
    try await checkDateTextsTick(liveDateTextProgram)
}

@MainActor
func checkInterpolatedLiveDateTextsTickWithoutBlockingTheMainThread() async throws {
    try await checkDateTextsTick(liveInterpolatedDateTextProgram)
}

@MainActor
private func checkDateTextsTick(_ source: String) async throws {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    let first = try #require(live.image())
    var changed = false
    let deadline = ContinuousClock.now + .seconds(4)
    while !changed, ContinuousClock.now < deadline {
        let start = ContinuousClock.now
        try await Task.sleep(for: .milliseconds(200))
        #expect(start.duration(to: .now) < .seconds(1), "the main thread stalled while a date text was ticking")
        changed = live.image() != first
    }
    #expect(changed, "a timer text did not tick")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
