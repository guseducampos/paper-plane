import SwiftUI

struct TriviaResponse: Codable {
    let results: [Trivia]
}

struct Trivia: Codable, Identifiable {
    var id: String { question }
    let question: String
    let correct_answer: String
    let incorrect_answers: [String]

    var options: [String] {
        (incorrect_answers + [correct_answer]).sorted()
    }
}

enum LoadState {
    case idle, loading, loaded([Trivia]), failed(String)
}

struct ContentView: View {
    @State private var state: LoadState = .idle
    @State private var index = 0
    @State private var score = 0

    func load() async {
        state = .loading
        do {
            let url = URL(string: "https://opentdb.com/api.php?amount=5&type=multiple")!
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(TriviaResponse.self, from: data)
            state = .loaded(decoded.results)
        } catch {
            state = .failed("\(error)")
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            switch state {
            case .idle:
                Button("Start") { Task { await load() } }
            case .loading:
                ProgressView("Loading questions")
            case .failed(let message):
                Text(message)
                Button("Retry") { Task { await load() } }
            case .loaded(let questions):
                if index < questions.count {
                    let q = questions[index]
                    Text(q.question).font(.title3)
                    ForEach(q.options, id: \.self) { option in
                        Button(option) {
                            if option == q.correct_answer { score += 1 }
                            index += 1
                        }
                        .buttonStyle(.bordered)
                    }
                } else {
                    Text("Score: \(score)/\(questions.count)").font(.largeTitle)
                }
            }
        }
        .padding()
    }
}
