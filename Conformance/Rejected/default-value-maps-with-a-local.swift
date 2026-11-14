func run() {
    let k = 3
    func show(_ values: [Int] = [1, 2].map { $0 * k }) { print(values) }
    show()
}
run()
