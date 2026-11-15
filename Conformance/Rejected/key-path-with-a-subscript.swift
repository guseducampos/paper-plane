struct Item {
    let tags: [String]
}

let items = [Item(tags: ["a"])]
print(items.map(\.tags[0]))
