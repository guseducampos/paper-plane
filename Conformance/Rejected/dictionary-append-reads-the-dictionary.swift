var lists: [String: [Int]] = [:]
lists["a", default: []].append(lists.count)
print(lists.count)
