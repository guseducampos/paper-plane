class Shape {
    func area() -> Double { 0 }
}

print(Shape().area())

class Square {
    override func area() -> Double { 4 }
}
