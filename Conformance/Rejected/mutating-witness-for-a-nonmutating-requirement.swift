protocol Resettable {
    func reset()
}

struct Box: Resettable {
    var value = 1
    mutating func reset() {
        value = 0
    }
}
print("never")
