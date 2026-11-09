enum Pair {
    case two(Int, Int)
}

func check(_ pair: Pair) {
    let x = 5
    if case .two(let x, x) = pair {
        print("if match", x)
    } else {
        print("if no match")
    }
    switch pair {
    case .two(let x, x):
        print("switch match", x)
    default:
        print("switch no match")
    }
}

check(.two(3, 3))
check(.two(3, 5))
