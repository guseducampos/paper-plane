enum Category: String, CaseIterable, Identifiable, Hashable {
    case food = "Food"
    case travel = "Travel"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .food: return "Eat"
        case .travel: return "Go"
        }
    }
}

struct Point: Equatable, Hashable {
    let x: Int
    let y: Int
}

struct Item: Identifiable, Hashable {
    let id: Int
    var name: String
    var tags: [String]
    var category: Category?
}

enum Shape: Equatable {
    case circle(radius: Double)
    case square(Double)
}

let items = [Item(id: 1, name: "A", tags: ["x"], category: .food), Item(id: 2, name: "B", tags: [], category: nil)]
for item in items {
    print(item.id, item.name, item.tags.count)
}
for category in Category.allCases {
    print(category.id, category.label)
}
let p = Point(x: 1, y: 2)
print(p.x + p.y)
let shape = Shape.circle(radius: 2)
switch shape {
case .circle(let radius): print(radius)
case .square(let side): print(side)
}
