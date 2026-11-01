func same(a: String?, b: String?) -> Bool { return a == b }
func different(a: Int?, b: Int?) -> Bool { return a != b }
func dirty() -> Int {
    let x = 5
    let y = 6
    return x + y
}
print(same(a: nil, b: nil), same(a: "x", b: nil), same(a: "x", b: "x"))
print(dirty())
print(different(a: nil, b: nil), different(a: 1, b: nil), different(a: 1, b: 2))
let compare: (Int?, Int?) -> Bool = { $0 == $1 }
print(compare(nil, nil), compare(3, 3), compare(3, 4))
