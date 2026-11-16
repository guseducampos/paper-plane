outer: for n in [1, 2] {
    let total = [1, 2].reduce(into: 0) { acc, x in
        if x == n { break outer }
        acc += x
    }
    print(total)
}
