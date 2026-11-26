var words: [String: String] = ["k": "a"]
words["k"]?.append("x")
print(words["k"] ?? "-")
