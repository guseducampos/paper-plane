enum E { case a, b }
struct T { var a: E }
struct U { var x: T }
let t = U(x: T(a: .b))
let e = E.a
switch e {
case t.x.a: print("match")
default: print("no")
}
