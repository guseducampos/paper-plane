let base = 1
struct Holder {
    static let base = 2
    var value = base
}
print(Holder().value)
