func show<T>(_ x: T) -> T {
    print(x)
    return x
}

let r: Int? = show(5)
let d: Double = show(5)
let s: Double? = show(2.5)
print(r ?? 0, d, s ?? 0)
let t: String? = show("a")
let u: Bool = show(true)
let v: Int = show(3)
print(t ?? "", u, v)
let n = 4
let w: Int? = show(n)
print(w ?? 0)
