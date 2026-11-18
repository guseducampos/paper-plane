struct Tag<T> {
    let value: T
}

let t = Tag<() -> Void>(value: {})
print(type(of: t))
