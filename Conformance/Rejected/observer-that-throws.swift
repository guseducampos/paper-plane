struct Item {
    var name = "a" {
        didSet throws { print(name) }
    }
}
var item = Item()
item.name = "b"
