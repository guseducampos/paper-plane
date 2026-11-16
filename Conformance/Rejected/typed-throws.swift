enum Failure: Error {
    case broken
}

func work() throws(Failure) -> Int {
    throw .broken
}

print((try? work()) ?? 0)
