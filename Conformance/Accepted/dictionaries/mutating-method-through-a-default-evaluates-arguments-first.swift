func fallback() -> [Int] {
    print("default")
    return []
}

func value(_ n: Int) -> Int {
    print("value \(n)")
    return n
}

func run() {
    var lists: [String: [Int]] = [:]
    let size = { lists.count }
    lists["c", default: fallback()].append(value(5))
    lists["d", default: []].append(size())
    lists["e", default: []].append(lists.count)
    print(lists["c"] ?? [], lists["d"] ?? [], lists["e"] ?? [])
}

run()
