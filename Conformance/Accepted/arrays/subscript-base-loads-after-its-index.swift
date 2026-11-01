struct Table {
    var values = [1, 2]
    mutating func swapIn() -> Int {
        values = [5, 6]
        return 0
    }
    mutating func total() -> Int {
        return values[swapIn()] + values[1]
    }
}
func nested() {
    var grid = [[1, 2], [3, 4]]
    func pick() -> Int {
        grid = [[7, 8], [9, 10]]
        return 1
    }
    print(grid[pick()][0])
}
struct Counter {
    var count = 1
    func scaled(_ extra: Int) -> Int { count * 100 + extra }
    mutating func bump() -> Int {
        count = 2
        return 5
    }
}
func methodBase() {
    var counter = Counter()
    print(counter.scaled(counter.bump()))
}
func run() {
    var table = Table()
    print(table.total())
}
run()
nested()
methodBase()
