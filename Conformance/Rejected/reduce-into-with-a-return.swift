let words = ["a", "b", "a"]
let counts = words.reduce(into: [String: Int]()) { counts, word in
    if word == "b" { return }
    counts[word, default: 0] += 1
}
print(counts.count)
