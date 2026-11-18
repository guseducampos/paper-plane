func run(_ value: inout Int, _ body: () -> Void) {
    body()
    value += 1
}

func demo() {
    var total = 0
    run(&total) { total += 1 }
    print(total)
}

demo()
