func run() {
    var values = [1, 2, 3]
    let readAt = { (index: Int) -> Int in values[index] }
    values.append(4)
    print("closure reads", readAt(3))
    let divideBy = { (divisor: Int) -> Int in 100 / divisor }
    print("closure divides", divideBy(5))
    print("closure divides", divideBy(values.count - 4))
    print("unreachable")
}
run()
