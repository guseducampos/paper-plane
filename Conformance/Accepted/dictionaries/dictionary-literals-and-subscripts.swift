var ages: [String: Int] = ["Ann": 31, "Bob": 27]
print(ages.count, ages.isEmpty)
print(ages["Ann"] ?? -1, ages["Zed"] ?? -1)
if let bob = ages["Bob"] {
    print("Bob is \(bob)")
}
ages["Cy"] = 40
ages["Ann"] = 32
print(ages.count, ages["Ann"] ?? -1, ages["Cy"] ?? -1)
ages["Bob"] = nil
print(ages.count, ages["Bob"] == nil)
let missing: Int? = nil
ages["Cy"] = missing
print(ages.count)
print(ages.keys.sorted(), ages.values.sorted())

var empty: [Int: String] = [:]
print(empty.isEmpty)
empty[3] = "three"
print(empty[3] ?? "none", empty.count)

var counts = [String: Int]()
for word in ["a", "b", "a", "c", "a"] {
    counts[word, default: 0] += 1
}
print(counts.keys.sorted().map { "\($0)=\(counts[$0] ?? 0)" })

var groups: [String: [Int]] = [:]
groups["odd", default: []].append(1)
groups["odd", default: []].append(3)
groups["even", default: []].append(2)
print(groups["odd"] ?? [], groups["even"] ?? [], groups["none", default: [9]])

let inferred = ["x": 1.5, "y": 2.5]
print(inferred["x"] ?? 0, inferred.count)

print(counts.removeValue(forKey: "a") ?? -1, counts.removeValue(forKey: "q") ?? -1, counts.count)
print(counts.updateValue(10, forKey: "b") ?? -1, counts.updateValue(5, forKey: "new") ?? -1, counts["b"] ?? 0, counts["new"] ?? 0)
counts.removeAll()
print(counts.isEmpty)
