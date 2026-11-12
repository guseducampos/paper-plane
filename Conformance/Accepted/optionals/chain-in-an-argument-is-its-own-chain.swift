struct B { var c: Int }
struct S { func f(_ x: Int?) -> Int { x ?? -1 } }
let a: S? = S()
let b: B? = nil
print(a?.f(b?.c) ?? 99)
