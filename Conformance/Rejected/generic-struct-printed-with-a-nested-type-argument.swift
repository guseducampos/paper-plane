struct Outer {
    struct Inner {
        let v: Int
    }
}

struct Tag<T> {
    let value: T
}

print(Tag<Outer.Inner>(value: Outer.Inner(v: 1)))
