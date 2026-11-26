protocol Shape { var area: Double { get } }
let areas: [any Shape: Int] = [:]
print(areas.count)
