protocol Shape {
    var area: Double { get }
}

struct Square: Shape {
    var area: Double { 4 }
}

func make() -> some Shape {
    Square()
}
print(make().area)
