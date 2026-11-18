func run() {
    func bump(_ value: inout Int) {
        value += 1
    }
    var count = 0
    bump(&count)
    print(count)
}

run()
