struct Point {
    private var x = 1
    private func doubled() -> Int { x * 2 }
    private var tripled: Int { x * 3 }
    var total: Int { doubled() + tripled }
    func x(scale: Int) -> Int { x * scale }
}
print(Point().total)
print(Point().x(scale: 4))
