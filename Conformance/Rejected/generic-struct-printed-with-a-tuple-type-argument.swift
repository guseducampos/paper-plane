struct Tag<T> {
    let value: T
}

print(Tag<(a: [Int], b: Int)>(value: (a: [1], b: 2)))
