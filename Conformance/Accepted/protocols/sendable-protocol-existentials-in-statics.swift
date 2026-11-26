protocol Shape: Sendable {
    var area: Double { get }
}

struct Square: Shape {
    let side: Double
    var area: Double { side * side }
}

enum Defaults {
    static let shape: any Shape = Square(side: 3)
    static let shapes: [any Shape] = [Square(side: 1), Square(side: 2)]
}

func keep<T: Sendable>(_ value: T) -> Int { 1 }

print(Defaults.shape.area, Defaults.shapes.count, keep(Defaults.shape))
