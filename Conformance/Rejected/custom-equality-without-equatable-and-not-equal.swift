struct Loose {
    var value: Int

    static func == (lhs: Loose, rhs: Loose) -> Bool {
        lhs.value == rhs.value
    }
}

print(Loose(value: 1) != Loose(value: 2))
