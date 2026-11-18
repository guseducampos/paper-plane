func first<T: Hashable>(_ x: T) -> Bool { var s: Set<T> = []; let r = s.insert(x); return r.inserted }
func second<T>(_ x: T) -> Int { var s: [T] = []; s.append(x); let p = (inserted: true, memberAfterInsert: x); return Set([p.memberAfterInsert]).count }
print(first(1))
