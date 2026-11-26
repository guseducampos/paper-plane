protocol Shape {
    var area: Double { get }
}

struct Circle: Shape {
    var area: Int { 3 }
}
print(Circle().area)
