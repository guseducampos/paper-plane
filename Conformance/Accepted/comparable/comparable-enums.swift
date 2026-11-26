enum Size: Comparable {
    case small, medium, large
}

enum Priority: Int, Comparable {
    case low = 3
    case high = 1

    static func < (lhs: Priority, rhs: Priority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum Level: Comparable {
    case beginner, expert

    static func < (lhs: Level, rhs: Level) -> Bool {
        lhs == .expert && rhs == .beginner
    }
}

print(Size.small < .large, Size.large < .medium, Size.medium >= .medium, Size.large > .small)
print([Size.large, .small, .medium, .small].sorted().map { "\($0)" })
print([Size.large, .small].min() ?? .medium, max(Size.small, .medium), min(Size.large, .medium))
print(Priority.low < .high, [Priority.low, .high].sorted().map { "\($0)" }, Priority.high > .low)
print(Level.beginner < .expert, [Level.beginner, .expert].sorted().map { "\($0)" })
