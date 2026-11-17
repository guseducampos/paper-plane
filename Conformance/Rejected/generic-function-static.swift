struct Tools {
    static func first<T>(_ items: [T]) -> T? {
        items.first
    }
}

print(Tools.first([1]) ?? 0)
