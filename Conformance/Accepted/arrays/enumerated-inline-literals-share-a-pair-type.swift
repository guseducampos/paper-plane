var all = [1, 2].enumerated().map { $0 }
all = [3].enumerated().map { $0 }
print(all.count)
for (index, value) in ["a", "b"].enumerated() {
    print(index, value)
}
