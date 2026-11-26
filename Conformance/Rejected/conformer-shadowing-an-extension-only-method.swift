protocol Shape {
    var name: String { get }
}

extension Shape {
    func summary() -> String { "shape " + name }
}

struct Square: Shape {
    var name: String { "square" }
    func summary() -> String { "own summary" }
}

let erased: any Shape = Square()
print(Square().summary(), erased.summary())
