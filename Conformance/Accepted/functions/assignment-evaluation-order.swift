func run() {
    var log = ""
    func index(_ value: Int) -> Int {
        log += "i\(value) "
        return value
    }
    func value(_ value: Int) -> Int {
        log += "v\(value) "
        return value
    }
    var array = [0, 0, 0, 0]
    array[index(1)] = value(10)
    array[index(2)] += value(5)
    print(array)
    print(log)
    log = ""
    let sum = value(1) + value(2) * value(3)
    print(sum)
    print(log)
    log = ""
    var nested = [[0, 0], [0, 0]]
    nested[index(0)][index(1)] = value(7)
    print(nested)
    print(log)
}
run()
