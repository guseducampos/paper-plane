struct Item {
    let name: String
}

let path = \Item.name
print(Item(name: "a")[keyPath: path])
