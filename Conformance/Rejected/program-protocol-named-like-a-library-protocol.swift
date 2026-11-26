protocol Identifiable {
    var key: String { get }
}

struct Item: Identifiable {
    var key: String { "a" }
}
print(Item().key)
