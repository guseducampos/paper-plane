enum Failure: Error {
    case broken
}

func work() throws -> Int {
    throw Failure.broken
}

func caller() -> Int {
    return try work()
}

print(caller())
