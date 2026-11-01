struct Box {
    var text = "x"
    mutating func run(_ action: () -> Void) {
        text = "y"
        action()
    }
}
func test() {
    var box = Box()
    let reader = { print(box.text) }
    print("before")
    box.run(reader)
    print("after")
}
test()
