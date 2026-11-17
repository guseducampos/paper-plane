struct Pair<T: Equatable> {
    let a: T
    let b: T

    func smaller() -> T {
        a < b ? a : b
    }
}

let pair: Pair<Int> = Pair(a: 1, b: 2)
print(pair.smaller())
