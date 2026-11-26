protocol Link {
    var value: Int { get }
}

struct Chain: Link {
    let value: Int
    let next: (any Link)?
}

print(Chain(value: 1, next: nil).value)
