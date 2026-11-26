protocol Shape { var area: Double { get } }
let a: [any Shape] = []
print(a == a)
