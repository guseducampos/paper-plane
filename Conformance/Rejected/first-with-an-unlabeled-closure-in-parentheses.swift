let numbers = [3, 1, 4]
print(numbers.first({ $0 > 1 }) ?? 0)
