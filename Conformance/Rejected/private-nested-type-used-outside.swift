struct Outer {
    private struct Secret {
        let value: Int
    }

    func reveal() -> Int {
        Secret(value: 3).value
    }
}

print(Outer.Secret(value: 1).value)
