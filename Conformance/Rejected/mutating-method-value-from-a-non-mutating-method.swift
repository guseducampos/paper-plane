struct Counter {
    var value = 0
    mutating func bump() {
        value += 1
    }
    func run() {
        let f = bump
        _ = f
    }
}

Counter().run()
