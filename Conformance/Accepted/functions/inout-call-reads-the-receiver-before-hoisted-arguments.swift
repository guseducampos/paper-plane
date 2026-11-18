final class Logger {
    let name: String
    init(name: String) { self.name = name }
    func record(_ tag: Int, _ value: inout Int) {
        value += tag
        print(name, value)
    }
}

func run() {
    var logger = Logger(name: "first")
    var total = 0
    func swapLogger() -> Int {
        logger = Logger(name: "second")
        return 5
    }
    logger.record(swapLogger(), &total)
    logger.record(1, &total)
}

run()
