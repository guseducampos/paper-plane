struct Question {
    let prompt: String
    let answer: Int

    static let sample = Question(prompt: "Two plus two?", answer: 4)
    static let maximumScore = 10

    static var count: Int { all.count }

    static func make(_ prompt: String) -> Question {
        Question(prompt: prompt, answer: maximumScore)
    }

    func describe() -> String {
        "\(prompt) \(answer) of \(Self.maximumScore)"
    }
}

extension Question {
    static let all: [Question] = [
        Question(prompt: "First", answer: 1),
        .sample,
        make("Third"),
    ]

    init(prompt: String) {
        self.init(prompt: prompt, answer: 0)
    }

    var isZero: Bool { answer == 0 }

    func doubled() -> Int {
        answer * 2
    }
}

enum Level {
    case easy, hard

    static let ordered: [Level] = [.easy, .hard]
    static var hardest: Level { .hard }
}

extension Level {
    var points: Int {
        switch self {
        case .easy: return 1
        case .hard: return 3
        }
    }
}

func traced(_ value: Int) -> Int {
    print("initializing \(value)")
    return value
}

struct Lazy {
    static let value = traced(7)
}

print("start")
print(Question.sample.describe())
print(Question.count, Question.all[2].prompt, Question.all[2].answer)
print(Question(prompt: "Empty").isZero, Question.sample.doubled())
let chosen: Question = .sample
print(chosen.prompt)
print(Level.ordered.map { $0.points }, Level.hardest.points)
print(Lazy.value, Lazy.value)
