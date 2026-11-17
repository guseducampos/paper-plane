func first<T>(_ items: [T]) -> T? where T: Equatable {
    items.first
}

print(first([1]) ?? 0)
