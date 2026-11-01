func greet(_ name: String, times: Int = 1, punctuation: String = "!") -> String {
    var result = ""
    var i = 0
    while i < times {
        result += "hello \(name)\(punctuation) "
        i += 1
    }
    return result
}
print(greet("ann"))
print(greet("bob", times: 2))
print(greet("cy", punctuation: "?"))
print(greet("di", times: 2, punctuation: "."))
func area(width: Int = 2, height: Int = 3) -> Int {
    return width * height
}
print(area())
print(area(width: 10))
print(area(height: 10))
print(area(width: 4, height: 5))
func between(_ low: Int, and high: Int) -> Int {
    return high - low
}
print(between(3, and: 10))
func scaled(by factor: Int, _ value: Int) -> Int {
    return factor * value
}
print(scaled(by: 3, 4))
func withInternalName(external internalName: Int) -> Int {
    return internalName + 1
}
print(withInternalName(external: 41))
