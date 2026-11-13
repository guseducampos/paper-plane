struct Item {
    func describe() -> String { "item" }
}

let item = Item()
let f = item.describe
print(f())
