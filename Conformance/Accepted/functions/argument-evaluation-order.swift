func run() {
    var counter = 0
    func next() -> Int {
        counter += 1
        return counter
    }
    func subtract(_ a: Int, _ b: Int) -> Int {
        return a - b
    }
    func combine(_ a: Int, _ b: Int, _ c: Int) -> String {
        return "\(a)-\(b)-\(c)"
    }
    print(subtract(next(), next()))
    print(combine(next(), next(), next()))
    print(next() - next() - next())
    print(next() * 10 + next())
    let list = [next(), next(), next()]
    print(list)
    print("\(next()) \(next()) \(next())")
    print(next(), next(), next())
    print(counter)
}
run()
