struct Box<T, T> {
    let value: T
}

let box = Box<Int, Int>(value: 1)
print(box.value)
