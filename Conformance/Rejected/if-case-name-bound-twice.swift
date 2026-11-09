enum Pair {
    case two(Int, Int)
}

let pair = Pair.two(1, 2)
if case .two(let a, let a) = pair {
    print(a)
}
