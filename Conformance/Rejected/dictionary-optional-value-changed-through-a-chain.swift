var groups: [String: [Int]] = ["a": []]
groups["a"]?.append(1)
print(groups.count)
