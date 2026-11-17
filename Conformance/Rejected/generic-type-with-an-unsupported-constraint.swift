struct Ranked<Value: Comparable> {
    let values: [Value]
}

let ranked: Ranked<Int> = Ranked(values: [3, 1])
print(ranked.values.count)
