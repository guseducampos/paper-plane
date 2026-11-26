let scores = [Score(value: 3), Score(value: 1), Score(value: 2)]
print(scores.sorted().map(\.value), scores.max()?.value ?? 0)

struct Score {
    let value: Int
}

extension Score: Comparable {
    static func < (lhs: Score, rhs: Score) -> Bool {
        lhs.value < rhs.value
    }
}

enum Rank {
    case bronze, silver, gold
}

extension Rank: Comparable {}

print(Rank.gold > .silver, [Rank.gold, .bronze, .silver].sorted().map { "\($0)" })
