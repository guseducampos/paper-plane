import SwiftUI

struct Choice: Identifiable {
    let id: Int
    let text: LocalizedStringResource
}

struct Question: Identifiable {
    let id: Int
    let prompt: LocalizedStringResource
    let choices: [Choice]
    let correctChoiceID: Int

    init(id: Int, prompt: LocalizedStringResource, answers: [LocalizedStringResource], correct: Int) {
        self.id = id
        self.prompt = prompt
        self.choices = answers.enumerated().map { Choice(id: $0.offset, text: $0.element) }
        self.correctChoiceID = correct
    }

    var correctAnswer: LocalizedStringResource {
        choices.first { $0.id == correctChoiceID }?.text ?? ""
    }
}

extension Question {
    static let all: [Question] = [
        Question(id: 1, prompt: "Which planet is known as the Red Planet?",
                 answers: ["Venus", "Mars", "Jupiter", "Mercury"], correct: 1),
        Question(id: 2, prompt: "What is the largest ocean on Earth?",
                 answers: ["Atlantic", "Indian", "Pacific", "Arctic"], correct: 2),
        Question(id: 3, prompt: "How many sides does a hexagon have?",
                 answers: ["Five", "Six", "Seven", "Eight"], correct: 1),
        Question(id: 4, prompt: "Which gas do plants absorb from the air?",
                 answers: ["Oxygen", "Nitrogen", "Helium", "Carbon dioxide"], correct: 3),
    ]
}

enum ChoiceState {
    case idle, correct, wrong, dimmed

    var symbolName: String {
        switch self {
        case .idle, .dimmed: "circle"
        case .correct: "checkmark.circle.fill"
        case .wrong: "xmark.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .idle: .accentColor
        case .correct: .green
        case .wrong: .red
        case .dimmed: .secondary
        }
    }
}

struct ContentView: View {
    @State private var questionIndex = 0
    @State private var selectedChoiceID: Int?
    @State private var score = 0
    @State private var isFinished = false

    private let questions = Question.all

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if isFinished {
                ResultsView(score: score, total: questions.count, onRestart: restart)
            } else {
                let question = questions[questionIndex]
                QuizHeader(number: questionIndex + 1, total: questions.count, score: score)
                Text(question.prompt)
                    .font(.title2)
                    .fontWeight(.semibold)
                ChoiceList(
                    choices: question.choices,
                    correctChoiceID: question.correctChoiceID,
                    selectedChoiceID: $selectedChoiceID,
                    score: $score
                )
                Spacer(minLength: 0)
                if let selectedChoiceID {
                    FeedbackBar(
                        isCorrect: selectedChoiceID == question.correctChoiceID,
                        correctAnswer: question.correctAnswer,
                        isLastQuestion: questionIndex == questions.count - 1,
                        onNext: advance
                    )
                }
            }
        }
        .padding(24)
        .frame(width: 420, height: 480, alignment: .topLeading)
    }

    private func advance() {
        selectedChoiceID = nil
        if questionIndex < questions.count - 1 {
            questionIndex += 1
        } else {
            isFinished = true
        }
    }

    private func restart() {
        questionIndex = 0
        selectedChoiceID = nil
        score = 0
        isFinished = false
    }
}

struct QuizHeader: View {
    let number: Int
    let total: Int
    let score: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Question \(number) of \(total)")
                Spacer()
                Text("Score: \(score)")
                    .monospacedDigit()
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            ProgressView(value: Double(number), total: Double(total))
        }
    }
}

struct ChoiceList: View {
    let choices: [Choice]
    let correctChoiceID: Int
    @Binding var selectedChoiceID: Int?
    @Binding var score: Int

    var body: some View {
        VStack(spacing: 10) {
            ForEach(choices) { choice in
                ChoiceRow(text: choice.text, state: state(for: choice.id)) {
                    select(choice.id)
                }
                .disabled(selectedChoiceID != nil)
            }
        }
    }

    private func state(for choiceID: Int) -> ChoiceState {
        guard let selectedChoiceID else { return .idle }
        if choiceID == correctChoiceID { return .correct }
        return choiceID == selectedChoiceID ? .wrong : .dimmed
    }

    private func select(_ choiceID: Int) {
        guard selectedChoiceID == nil else { return }
        selectedChoiceID = choiceID
        if choiceID == correctChoiceID {
            score += 1
        }
    }
}

struct ChoiceRow: View {
    let text: LocalizedStringResource
    let state: ChoiceState
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack {
                Text(text)
                Spacer()
                Image(systemName: state.symbolName)
                    .foregroundStyle(state.tint)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(state.tint.opacity(state == .idle ? 0.08 : 0.15), in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

struct FeedbackBar: View {
    let isCorrect: Bool
    let correctAnswer: LocalizedStringResource
    let isLastQuestion: Bool
    let onNext: () -> Void

    private var message: Text {
        isCorrect ? Text("Correct!") : Text("Not quite. The answer is \(Text(correctAnswer).bold()).")
    }

    private var nextTitle: LocalizedStringKey {
        isLastQuestion ? "See Results" : "Next"
    }

    var body: some View {
        HStack {
            Label {
                message
            } icon: {
                Image(systemName: isCorrect ? "checkmark.seal.fill" : "xmark.seal.fill")
                    .foregroundStyle(isCorrect ? .green : .red)
            }
            Spacer()
            Button(nextTitle, action: onNext)
                .buttonStyle(.borderedProminent)
        }
    }
}

struct ResultsView: View {
    let score: Int
    let total: Int
    let onRestart: () -> Void

    private var headline: LocalizedStringKey {
        score == total ? "Perfect score!" : "Quiz complete"
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: score == total ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text(headline)
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("You answered \(score) of \(total) questions correctly.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Play Again", action: onRestart)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
