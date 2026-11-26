protocol Shape { var area: Double { get } }
struct Square: Shape { var area: Double { 4 } }
struct Holder { let shape: any Shape }
enum Defaults { static let holder = Holder(shape: Square()) }
print(Defaults.holder.shape.area)
