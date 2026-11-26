protocol Shape {
    var area: Double { get }
    var name: String { get }
    func describe() -> String
    func scaled(by factor: Double) -> Double
}

extension Shape {
    func describe() -> String {
        "\(name) with area \(area)"
    }

    func summary() -> String {
        "shape " + name
    }
}

struct Circle: Shape {
    let radius: Double
    let name = "circle"
    var area: Double { 3 * radius * radius }

    func scaled(by factor: Double) -> Double {
        area * factor
    }
}

struct Square {
    var side: Double
    var area: Double { side * side }
    var name: String { "square" }

    func describe() -> String {
        "a square of side \(side)"
    }

    func summary() -> String {
        "own summary"
    }

    func scaled(by factor: Double) -> Double {
        side * factor
    }
}

extension Square: Shape {}

enum Blob: Shape {
    case small, large

    var area: Double { self == .small ? 1 : 10 }
    var name: String { "blob" }

    func scaled(by factor: Double) -> Double {
        area + factor
    }
}

let shapes: [any Shape] = [Circle(radius: 1), Square(side: 2), Blob.large]
for shape in shapes {
    print(shape.name, shape.area, shape.describe(), shape.summary(), shape.scaled(by: 2))
}
let square = Square(side: 3)
print(square.summary(), square.describe())
let erased: any Shape = square
print(erased.summary(), erased.describe())
let circle = Circle(radius: 2)
print(circle.describe(), circle.summary())
print(shapes.map { $0.area }.reduce(0, +))
let mixed = [Circle(radius: 2), Square(side: 1)] as [any Shape]
print(mixed.count, mixed[1].name)
let bare: Shape = Blob.small
print(bare.describe())
var current: any Shape = Circle(radius: 1)
print(current.area)
current = Square(side: 5)
print(current.area)
let largest = shapes.max { $0.area < $1.area }
print(largest?.name ?? "none")
print(shapes.sorted { $0.area > $1.area }.map { $0.name })
