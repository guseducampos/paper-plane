let a = 100
struct S {
    static let a = 1
    var b = a
}
print(S().b)
