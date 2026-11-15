struct Outer {
    typealias Value = Int
    let value: Value
}

print(Outer(value: 1).value)
