struct Item {
    let name = "a" {
        didSet { print(name) }
    }
}
print(Item().name)
