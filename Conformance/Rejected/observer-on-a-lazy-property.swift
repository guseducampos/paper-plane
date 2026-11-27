struct Item {
    lazy var level = 0 {
        didSet { print(level) }
    }
}
var item = Item()
item.level = 2
