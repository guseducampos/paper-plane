struct Item {
    var stored = 0
    var name: Int {
        get { stored }
        didSet { print(name) }
    }
}
print(Item().name)
