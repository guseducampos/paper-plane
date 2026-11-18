func both<T>(_ value: T, top: () -> Void, bottom: () -> Void) {
    print(value)
    top()
    bottom()
}
both(1) { print("a") } _: { print("b") }
