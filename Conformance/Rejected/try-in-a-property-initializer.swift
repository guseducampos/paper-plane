enum Failure: Error {
    case broken
}

func make() throws -> Int {
    throw Failure.broken
}

struct Box {
    var value = try make()
}

print(Box().value)
