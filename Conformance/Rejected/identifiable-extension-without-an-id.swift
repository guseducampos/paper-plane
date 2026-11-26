struct Item {
    let name: String
}

extension Item: Identifiable {}
print(Item(name: "a").name)
