struct Box {
    var text = "x"
    mutating func run(_ action: () -> Void) {
        action()
    }
}
func test() {
    var boxes = [Box()]
    let reader = { print(boxes.count) }
    print("before")
    boxes[0].run(reader)
    print("after")
}
test()
