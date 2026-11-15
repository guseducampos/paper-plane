func pick() -> Int? {
    print("base")
    return 2
}

func doubler() -> (Int) -> Int {
    print("transform")
    return { $0 * 2 }
}

let result = pick().map(doubler())
print(result ?? 0)
