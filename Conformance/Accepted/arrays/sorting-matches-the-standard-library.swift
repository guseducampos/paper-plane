func nan() -> Double {
    0.0 / 0.0
}

func numbers(_ count: Int, seed: Int) -> [Int] {
    var result: [Int] = []
    var state = seed
    for _ in 0..<count {
        state = (state * 1103515245 + 12345) % 2147483648
        result.append(state % 1000)
    }
    return result
}

print([2.0, 1.0, nan(), 0.5, 3.0].sorted())
print([nan(), 3.0, 1.0, nan(), 2.0].sorted(by: >))

for count in [0, 1, 2, 63, 64, 65, 130, 300, 1000] {
    let values = numbers(count, seed: count + 7)
    var comparisons = 0
    let ordered = values.sorted { left, right in
        comparisons += 1
        return left < right
    }
    var isOrdered = true
    var index = 1
    while index < ordered.count {
        if ordered[index - 1] > ordered[index] {
            isOrdered = false
        }
        index += 1
    }
    print(count, comparisons, ordered.first ?? -1, ordered.last ?? -1, isOrdered)
}

struct Entry {
    let key: Int
    let order: Int
}

var entries: [Entry] = []
for index in 0..<200 {
    entries.append(Entry(key: (index * 37) % 5, order: index))
}
let stable = entries.sorted { $0.key < $1.key }
var stableOK = true
for index in 0..<199 {
    if stable[index].key == stable[index + 1].key && stable[index].order > stable[index + 1].order {
        stableOK = false
    }
}
print(stableOK, stable[0].order, stable[199].order)

var calls: [String] = []
let small = [3, 1, 2].sorted { left, right in
    calls.append("\(left)<\(right)")
    return left < right
}
print(small, calls)
var descending: [Int] = []
for value in 0..<150 {
    descending.insert(value, at: 0)
}
var descendingCalls = 0
let rising = descending.sorted { left, right in
    descendingCalls += 1
    return left < right
}
print(rising.first ?? -1, rising.last ?? -1, descendingCalls)
