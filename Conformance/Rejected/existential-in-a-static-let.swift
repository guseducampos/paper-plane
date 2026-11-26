protocol Shape { var area: Double { get } }
struct Square: Shape { var area: Double { 4 } }
enum Defaults { static let shape: any Shape = Square() }
print(Defaults.shape.area)
