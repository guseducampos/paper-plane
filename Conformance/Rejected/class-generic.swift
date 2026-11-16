final class Box<Value> {
    var value: Value

    init(value: Value) {
        self.value = value
    }
}

print(Box(value: 1).value)
