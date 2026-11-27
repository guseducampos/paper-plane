struct Item {}

extension Item {
    var level = 0 {
        didSet { print(level) }
    }
}
print(Item())
