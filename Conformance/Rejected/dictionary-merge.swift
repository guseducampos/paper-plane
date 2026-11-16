var a = ["x": 1]
a.merge(["y": 2]) { first, _ in first }
print(a.count)
