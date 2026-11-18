func first<T: Hashable>(_ x: T) -> Int { let p = (value: x, count: 1); return Set([p.value]).count }
func second<T>(_ x: T) -> Int { let p = (value: x, count: 1); return Set([p.value]).count }
print(first(1))
