struct Box<T> {
    struct Inner {
        static var count = 0
    }
    let value: T
}

print(Box<Int>(value: 1).value)
