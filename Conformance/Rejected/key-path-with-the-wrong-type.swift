struct Item {
    let name: String
}

let items = [Item(name: "a")]
print(items.filter(\.name).count)
