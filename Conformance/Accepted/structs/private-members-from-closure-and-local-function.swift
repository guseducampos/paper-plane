struct Point {
    private var x = 2
    private func doubled() -> Int { x * 2 }
    func total() -> Int {
        let closure = { x + 1 }
        func local() -> Int { doubled() }
        return closure() + local()
    }
}
print(Point().total())
