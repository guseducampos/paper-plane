let x = 100
struct Outer {
    static let x = 1
    struct Inner {
        var v = x
        func f(_ p: Int = x) -> Int { p }
    }
}
print(Outer.Inner().v, Outer.Inner().f())
