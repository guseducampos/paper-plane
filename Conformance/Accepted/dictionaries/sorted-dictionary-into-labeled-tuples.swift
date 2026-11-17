let counts = ["b": 2, "a": 3, "c": 1]
let top: [(key: String, value: Int)] = counts.sorted { $0.value > $1.value }
for entry in top {
    print(entry.key, entry.value)
}
print(top.map(\.key))
var pair: (key: String, value: Int) = (key: "z", value: 9)
pair.value += 1
print(pair.key, pair.value)
let entries: [(key: String, value: Int)] = [(key: "x", value: 1), (key: "y", value: 2)]
print(entries.map(\.value).reduce(0, +))
let first: (key: String, value: Int)? = counts.min { $0.key < $1.key }
print(first?.key ?? "none")
