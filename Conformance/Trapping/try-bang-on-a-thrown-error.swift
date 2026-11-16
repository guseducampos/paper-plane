enum Failure: Error {
    case broken
}

func work(_ fail: Bool) throws -> Int {
    if fail { throw Failure.broken }
    return 1
}

print(try! work(false))
print("before")
print(try! work(true))
print("after")
