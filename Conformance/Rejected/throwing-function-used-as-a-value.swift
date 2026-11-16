enum Failure: Error {
    case broken
}

func work() throws -> Int {
    throw Failure.broken
}

let saved = work
print((try? saved()) ?? 0)
