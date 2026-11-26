protocol Shape { var area: Double { get } }
let shapes: Set<any Shape> = []
print(shapes.count)
