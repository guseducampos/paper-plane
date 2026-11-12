enum E { case a(Int), b }
struct S { func a(_ n: Int) -> E { .b } }
let s: S? = S()
let e = E.a(1)
if case s?.a(1) = e { print("match") } else { print("no") }
