let rows = [[1, 2], [3]].map { _ in [1, 2].reduce(into: 0) { x, _ in $0 += x } }
print(rows)
