struct Item {
    let name: String
}

extension Item: CustomStringConvertible {
    var description: String { name }
}
print(Item(name: "a"))
