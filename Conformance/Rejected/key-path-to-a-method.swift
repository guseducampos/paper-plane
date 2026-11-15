struct Item {
    let name: String
    func shout() -> String { name.uppercased() }
}

let items = [Item(name: "a")]
print(items.map(\.shout))
