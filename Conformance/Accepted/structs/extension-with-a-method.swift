struct Point {
    var x: Int
}
extension Point {
    func doubled() -> Int {
        return x * 2
    }
}
print(Point(x: 2).doubled())
