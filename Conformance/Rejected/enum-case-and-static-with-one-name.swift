enum Level {
    case easy, hard
    static var easy: Level { .hard }
}
print(Level.easy == .hard)
