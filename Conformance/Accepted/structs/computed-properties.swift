struct Rectangle {
    var width: Double
    var height: Double

    var area: Double {
        return width * height
    }

    var perimeter: Double {
        2 * (width + height)
    }

    var isSquare: Bool {
        width == height
    }

    var summary: String {
        return "\(width)x\(height) area \(area) square \(isSquare)"
    }
}
struct Circle {
    var radius: Int
    var diameter: Int { radius * 2 }
    var doubledDiameter: Int { diameter * 2 }
}
var rectangle = Rectangle(width: 3, height: 4)
print(rectangle.area, rectangle.perimeter, rectangle.isSquare)
print(rectangle.summary)
rectangle.width = 4
print(rectangle.area, rectangle.isSquare)
rectangle.height *= 2
print(rectangle.summary)
var circle = Circle(radius: 5)
print(circle.diameter, circle.doubledDiameter)
circle.radius += 1
print(circle.diameter, circle.doubledDiameter)
