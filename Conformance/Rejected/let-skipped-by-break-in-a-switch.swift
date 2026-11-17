enum Mode {
    case a, b
}
let mode = Mode.a
let flag = Bool.random()
let total: Int
switch mode {
case .a:
    if flag {
        break
    }
    total = 1
case .b:
    total = 2
}
print(total)
