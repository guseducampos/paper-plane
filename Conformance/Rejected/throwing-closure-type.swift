enum Failure: Error {
    case broken
}

let work: () throws -> Int = { throw Failure.broken }
print((try? work()) ?? 0)
