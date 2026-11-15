struct Outer {
    let value: Int
}

extension Outer {
    struct Inner {
        let label: String
    }
}

print(Outer.Inner(label: "a").label)
