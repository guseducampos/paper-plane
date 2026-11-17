struct Item {
    let name: String
}

struct Tagged<T: Hashable> {
    let value: T
}

let tagged: Tagged<Item> = Tagged(value: Item(name: "a"))
print(tagged.value.name)
