func box(width: Int = 2 * 3, height: Int = 10 - 4, label: String = "box" + "!") -> String {
    return "\(label) \(width)x\(height)"
}
print(box())
print(box(width: 1))
print(box(height: 9, label: "wide"))
func scaleAll(_ values: [Int], by factor: Int = 2) -> [Int] {
    var result: [Int] = []
    for value in values {
        result.append(value * factor)
    }
    return result
}
print(scaleAll([1, 2, 3]))
print(scaleAll([1, 2, 3], by: 10))
print(scaleAll([]))
func optionalDefault(_ value: Int? = nil) -> Int {
    return value ?? -1
}
print(optionalDefault())
print(optionalDefault(5))
print(optionalDefault(nil))
func closureDefault(_ transform: (Int) -> Int = { $0 + 100 }) -> Int {
    return transform(1)
}
print(closureDefault())
print(closureDefault({ $0 * 5 }))
func flagDefault(_ flag: Bool = true, _ other: Bool = !true) -> String {
    return "\(flag) \(other)"
}
print(flagDefault())
print(flagDefault(false))
print(flagDefault(false, true))
