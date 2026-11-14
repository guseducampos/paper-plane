struct Inner: Equatable {
    let value: Int
}

struct Outer: Hashable {
    let inner: Inner
}
