struct Pair<T> {
    let a: T
    let b: T

    func sum() -> T {
        a + b
    }
}

let pair: Pair<Int> = Pair(a: 1, b: 2)
print(pair.sum())
