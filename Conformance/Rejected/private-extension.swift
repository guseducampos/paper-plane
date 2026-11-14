struct Item {
    let x: Int
}

private extension Item {
    var doubled: Int { x * 2 }
}
print(Item(x: 3).doubled)
