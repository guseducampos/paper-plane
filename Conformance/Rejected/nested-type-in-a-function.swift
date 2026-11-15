func make() -> Int {
    struct Local {
        let value: Int
    }
    return Local(value: 1).value
}

print(make())
