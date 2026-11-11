enum E { case a, b }
struct S { var a: E }
let s: S? = S(a: .b)
let e = E.a
if case s?.a = e { print("match") } else { print("no") }
