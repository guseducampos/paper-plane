func key(_ name: String) -> String {
    print("key \(name)")
    return name
}

func value(_ number: Int) -> Int {
    print("value \(number)")
    return number
}

func fallback() -> Int {
    print("default")
    return 100
}

var values: [String: Int] = [:]
var lists: [String: [Int]] = [:]
values[key("a")] = value(1)
values[key("a"), default: fallback()] += value(2)
values[key("b"), default: fallback()] += value(values.count)
values[key(String(values.count))] = value(values.count)
lists[key("c"), default: []].append(value(5))
lists[key("c"), default: []].append(value(6))
print(values["a"] ?? 0, values["b"] ?? 0, values["2"] ?? 0, lists["c"] ?? [])
print(values[key("z"), default: fallback()])
print(values[key("a"), default: fallback()])
