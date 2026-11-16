func work() throws -> Int {
    throw 5
}

print((try? work()) ?? 0)
