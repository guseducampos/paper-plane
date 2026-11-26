protocol Shape {
    var area: Double { get }
}

struct Square: Shape, Equatable {
    var area: Double { 4 }
}

let first: any Shape = Square()
let second: any Shape = Square()
print(first == second)
