func half(_ n: Int) -> Int? {
    if n % 2 == 0 {
        return n / 2
    }
    return nil
}
for n in [8, 7, 0] {
    if let result = half(n) {
        print(n, "halves to", result)
    } else {
        print(n, "has no half")
    }
}
if let a = half(8), let b = half(a), let c = half(b) {
    print("three halvings", a, b, c)
}
if let a = half(8), let b = half(a), let c = half(b), let d = half(c) {
    print("four halvings", d)
} else {
    print("chain broke")
}
if let a = half(12), a > 5, let b = half(a) {
    print("conditions mix", a, b)
}
if let a = half(12), a > 6 {
    print("unreachable")
} else {
    print("guard clause failed")
}
let maybeName: String? = "Ada"
if let name = maybeName, name.count > 2, name.hasPrefix("A") {
    print(name.uppercased())
}
var optional: Int? = 5
if let value = optional {
    optional = nil
    print(value, optional)
}
if let value = optional {
    print("unreachable", value)
}
let number: Int? = 3
if let number = number {
    let number = number * 2
    print(number)
}
print(number)
