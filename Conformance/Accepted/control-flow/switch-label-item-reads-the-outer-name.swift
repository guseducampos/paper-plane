enum Pair {
    case one(Int)
    case two(Int, Int)
}

func check(_ pair: Pair) {
    let x = 5
    switch pair {
    case .one(let x), .two(let x, x):
        print("match", x)
    default:
        print("no match")
    }
}

check(.two(3, 3))
check(.two(3, 5))
check(.one(9))
