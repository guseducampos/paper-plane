let easy = "global"
enum Level {
    case easy, hard
    case custom(Int)
    static var first: Level { easy }
    static func make(_ value: Int) -> Level { custom(value) }
    static func pick(_ flag: Bool) -> Level { flag ? hard : easy }
    var name: String {
        switch self {
        case .easy: "easy"
        case .hard: "hard"
        case .custom(let value): "custom \(value)"
        }
    }
}
print(Level.first.name, Level.make(2).name, Level.pick(true).name, easy)
