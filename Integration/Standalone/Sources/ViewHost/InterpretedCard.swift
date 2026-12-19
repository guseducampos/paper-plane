import PaperPlane
import SwiftUI

struct InterpretedCard: View {
    let source: String
    @State private var card = CardSession()

    var body: some View {
        VStack(spacing: 0) {
            if let model = card.model {
                ProgramView(model: model, cardSizing: .inlineCard)
                    .id(model.serial)
            } else if let message = card.error {
                Text(message)
            } else {
                ProgressView()
            }
        }
        .onAppear { card.replace(with: source) }
        .onChange(of: source) { _, value in card.replace(with: value) }
        .onDisappear { card.close() }
    }
}

@MainActor
struct CardSession {
    private(set) var session: ProgramSession?
    private(set) var model: ProgramModel?
    private(set) var error: String?

    mutating func replace(with source: String) {
        close()
        switch compileProgram(source: source) {
        case .rejected(let diagnostics):
            error = diagnostics.map { "\($0.line):\($0.column): \($0.item)" }.joined(separator: "\n")
        case .compiled(let program):
            let candidate = ProgramSession(program, lazyRows: .onDemand, chrome: .contained)
            guard let model = candidate.makeProgramModel() else {
                error = candidate.failure?.message ?? "Missing ContentView"
                _ = candidate.close()
                return
            }
            session = candidate
            self.model = model
        }
    }

    @discardableResult
    mutating func close() -> LeakReport? {
        let report = session?.close()
        session = nil
        model = nil
        error = nil
        return report
    }
}
