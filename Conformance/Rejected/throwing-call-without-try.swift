enum Failure: Error {
    case broken
}

func work() throws -> Int {
    throw Failure.broken
}

let value = work()
print(value)
