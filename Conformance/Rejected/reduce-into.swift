let numbers = [1]
print(numbers.reduce(into: 0) { $0 += $1 })
