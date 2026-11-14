let a = [3, 1, 2].map { v in
    print("\(v)")
    return v
}
print(a)
let b = [3, 1, 2].filter { v in
    print(v)
    return v > 1
}
print(b)
var seen: [String] = []
let sorted = [3, 1, 2].sorted { left, right in
    seen.append("\(left)<\(right)")
    return left < right
}
print(sorted, seen)
