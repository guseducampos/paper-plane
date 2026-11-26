protocol Shape {
    var area: Double { get }
}

struct Square: Shape {
    var area: Double { 4 }
}

let kind: any Shape.Type = Square.self
print(kind)
