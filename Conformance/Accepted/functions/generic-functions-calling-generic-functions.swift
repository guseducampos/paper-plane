func first<T>(_ items: [T]) -> T? {
    items.first
}

func a<T>(_ x: [T]) -> T? {
    first(x)
}

func b<T: Equatable>(_ x: [T]) -> T? {
    first(x)
}

func countSame<T: Equatable>(_ x: [T]) -> Int {
    guard let head = b(x) else { return 0 }
    return x.filter { $0 == head }.count
}

print(a([3, 4]) ?? 0)
print(b(["p", "q"]) ?? "none")
print(a([String]()) ?? "empty")
print(countSame([1, 2, 1, 1]))
