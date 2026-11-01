struct Tally {
    var count = 7
    mutating func run(_ action: () -> Void) {
        count = 8
        action()
    }
}
func test() {
    var tally = Tally()
    let reader = { print(tally.count) }
    print("before")
    tally.run(reader)
    print("after")
}
test()
