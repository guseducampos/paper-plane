struct Point {
    var x: Int
}
func test() {
    var point: Point? = Point(x: 1)
    func replace() -> Int {
        point = nil
        return 9
    }
    print("before")
    point?.x = replace()
    print("after")
}
test()
