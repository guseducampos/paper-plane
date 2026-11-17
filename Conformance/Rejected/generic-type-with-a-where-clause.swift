struct Box<Value> where Value: Equatable {
    let value: Value
}

let box: Box<Int> = Box(value: 1)
print(box.value)
