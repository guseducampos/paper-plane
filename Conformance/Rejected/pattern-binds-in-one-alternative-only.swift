enum E { case a(Int), b }
switch E.a(1) {
case .a(let x), .b:
    print(x)
}
