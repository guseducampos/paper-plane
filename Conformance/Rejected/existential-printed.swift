protocol Shape {
    var area: Double { get }
}

struct Square: Shape {
    var area: Double { 4 }
}

let shape: any Shape = Square()
print(shape)
