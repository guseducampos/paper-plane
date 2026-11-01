enum E { case a(x: Int) }
let e = E.a(x: 1)
switch e {
case .a(z: let y):
    print(y)
}
