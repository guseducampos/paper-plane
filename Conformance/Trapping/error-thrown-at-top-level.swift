struct Failure: Error {
    let code: Int
}

func work(_ code: Int) throws -> Int {
    if code > 1 { throw Failure(code: code) }
    return code
}

print(try work(1))
print("before")
print(try work(2))
print("after")
