let scores = ["Ann": 3, "Bob": 7, "Cy": 5]

var total = 0
for (name, score) in scores {
    total += score
    if name == "Bob" {
        print("found Bob with \(score)")
    }
}
print(total)

for pair in scores where pair.value > 4 {
    total -= pair.value
}
print(total)

print(scores.map { key, value in "\(key):\(value)" }.sorted())
print(scores.map { $0.value * 2 }.sorted())
let sortedPairs = scores.sorted { $0.key < $1.key }
print(sortedPairs.map { $0.key }, sortedPairs.map(\.value))
let byScore = scores.sorted { $0.value > $1.value }
print(byScore.first?.key ?? "", byScore.last?.value ?? 0)
let high = scores.filter { $0.value > 4 }
print(high.count, high["Bob"] ?? 0, high["Ann"] == nil)
let doubled = scores.mapValues { $0 * 2 }
print(doubled["Cy"] ?? 0, doubled.count)
let labels = scores.compactMapValues { $0 > 4 ? "big \($0)" : nil }
print(labels.keys.sorted(), labels["Bob"] ?? "")
print(scores.contains { $0.value == 7 }, scores.contains(where: { $0.key == "Zed" }))
print(scores.first(where: { $0.value == 5 })?.key ?? "none")
print(scores.reduce(0) { $0 + $1.value })
print(scores.values.reduce(0, +), scores.keys.contains("Ann"), scores.values.contains(9))
print(scores.allSatisfy { $0.value > 0 }, scores.min { $0.value < $1.value }?.key ?? "", scores.max { $0.value < $1.value }?.key ?? "")
print(Array(scores.keys).sorted(), scores.keys.count, scores.values.map { $0 + 1 }.sorted())
let single = ["only": 1]
print(single.first?.key ?? "", single.first?.value ?? 0)
print(single.keys, single.values)
