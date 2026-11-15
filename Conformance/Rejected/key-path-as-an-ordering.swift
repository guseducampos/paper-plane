struct Item {
    let name: String
}

let items = [Item(name: "b"), Item(name: "a")]
print(items.sorted(by: \.name).count)
