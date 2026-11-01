enum Shape {
    case circle(Double)
    case rectangle(Double, Double)
    case square(side: Double)
    case unit
}
func area(_ shape: Shape) -> Double {
    switch shape {
    case .circle(let radius):
        return 3 * radius * radius
    case .rectangle(let width, let height):
        return width * height
    case .square(let side):
        return side * side
    case .unit:
        return 1
    }
}
func describe(_ shape: Shape) -> String {
    switch shape {
    case let .circle(radius):
        return "circle \(radius)"
    case let .rectangle(width, height):
        return "rectangle \(width) by \(height)"
    case .square(side: let side):
        return "square \(side)"
    case .unit:
        return "unit"
    }
}
let shapes: [Shape] = [.circle(2), .rectangle(2, 3.5), .square(side: 4), .unit]
for shape in shapes {
    print(describe(shape), area(shape))
}
var current = Shape.circle(1)
print(area(current))
current = .rectangle(10, 10)
print(area(current))
