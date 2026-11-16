enum Problem: Error {
    case bad
}

func load(_ fail: Bool) throws -> Int {
    defer { print("done") }
    if fail {
        throw Problem.bad
    }
    return 1
}

print((try? load(false)) ?? 0)
