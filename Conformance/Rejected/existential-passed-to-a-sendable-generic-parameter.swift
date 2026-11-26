protocol Shape { var area: Double { get } }
struct Square: Shape { var area: Double { 4 } }
func keep<T: Sendable>(_ value: T) -> Int { 1 }
let shape: any Shape = Square()
print(keep(shape))
