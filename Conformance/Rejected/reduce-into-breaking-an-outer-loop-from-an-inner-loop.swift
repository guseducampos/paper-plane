outer: for n in [1, 2] {
    let total = [1, 2].reduce(into: 0) { acc, x in
        for y in [x] {
            if y == n { break outer }
            acc += y
        }
    }
    print(total)
}
