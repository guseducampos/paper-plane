struct Box<T> {
    static let label = "box"
    let value: T
}

let box: Box<Int> = Box(value: 1)
print(box.value)
