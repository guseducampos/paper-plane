let words = ["one", "two", "three", "two"]
print(words.firstIndex(of: "two") ?? -1)
print(words.firstIndex(of: "four") == nil)
print(words.firstIndex(where: { $0.count > 3 }) ?? -1)
print(words.firstIndex { $0.hasPrefix("t") } ?? -1)
print(words.joined(separator: ", "))
print(words.joined())
print([String]().joined(separator: "-").isEmpty)
let maybe: [Int?] = [1, nil, 3]
print(maybe.compactMap { $0 })
print(words.compactMap { $0.count == 3 ? $0.uppercased() : nil })
var total = 0
[1, 2, 3].forEach { total += $0 }
print(total)
words.forEach { word in
    print(word.count)
}
print([1, 2, 3, 4].reduce(0, +))
print([1.5, 2.5].reduce(1, *))
print([10, 3].reduce(100, -))
