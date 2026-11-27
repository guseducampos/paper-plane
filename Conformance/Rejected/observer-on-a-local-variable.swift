func run() {
    var total = 0 {
        didSet { print("total", total) }
    }
    total = 2
}
run()
