final class Logger {
    let name: String
    init(name: String) { self.name = name }
    func record(_ value: inout Int) { value += 1; print(name, value) }
}

func run() {
    var logger = Logger(name: "first")
    var totals = [0, 0]
    func swapLogger() -> Int { logger = Logger(name: "second"); return 1 }
    logger.record(&totals[swapLogger()])
    print(totals)
}

run()
