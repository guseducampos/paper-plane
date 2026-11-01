struct Box {
    var value: Int

    func plus(_ amount: Int) -> Int {
        return value + amount
    }

    mutating func add(_ amount: Int) {
        value += amount
    }
}
func run() {
    var evaluations = 0
    func argument() -> Int {
        evaluations += 1
        return 10
    }
    let present: Box? = Box(value: 1)
    let absent: Box? = nil
    print(present?.plus(argument()))
    print(evaluations)
    print(absent?.plus(argument()))
    print(evaluations)
    var mutable: Box? = Box(value: 5)
    mutable?.add(argument())
    print(mutable?.value)
    print(evaluations)
    var none: Box? = nil
    none?.add(argument())
    print(none?.value)
    print(evaluations)
    mutable?.value = argument()
    none?.value = argument()
    print(mutable?.value, none?.value)
    print(evaluations)
    print((present?.value ?? argument()) + (absent?.value ?? argument()))
    print(evaluations)
}
run()
