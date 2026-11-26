struct Box<Value: Comparable>: Comparable {
    let value: Value

    static func < (lhs: Box, rhs: Box) -> Bool {
        lhs.value < rhs.value
    }
}
let box: Box<Int> = Box(value: 1)
print(box < Box(value: 2))
