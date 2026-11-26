protocol Shape {
    var area: Double { get }
}

struct Circle: Shape {
    let radius: Double
}
print(Circle(radius: 1).radius)
