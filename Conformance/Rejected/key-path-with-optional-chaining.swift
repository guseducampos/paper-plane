struct Item {
    let note: String?
}

let items = [Item(note: "a")]
print(items.map(\.note?.count))
