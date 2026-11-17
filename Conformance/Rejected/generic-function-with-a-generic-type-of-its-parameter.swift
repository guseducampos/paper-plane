struct Box<Value> {
    let value: Value
}

func unwrap<T>(_ box: Box<T>) -> T {
    box.value
}

let box: Box<Int> = Box(value: 1)
print(unwrap(box))
