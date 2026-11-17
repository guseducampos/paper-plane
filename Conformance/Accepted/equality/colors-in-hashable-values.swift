import SwiftUI

struct Donut: Identifiable, Hashable {
    let id: Int
    let name: String
    let color: Color
}

struct Theme: Equatable {
    var tint: Color
    var accents: [Color]
    var fallback: Color?
}

let donuts = [
    Donut(id: 0, name: "Classic", color: .brown),
    Donut(id: 1, name: "Strawberry", color: .pink),
    Donut(id: 2, name: "Matcha", color: Color.green),
]
print(donuts.firstIndex(of: Donut(id: 1, name: "Strawberry", color: .pink)) ?? -1)
print(donuts.firstIndex(of: Donut(id: 1, name: "Strawberry", color: .red)) ?? -1)
print(donuts.contains(Donut(id: 2, name: "Matcha", color: .green)))
print(Color.red == .red, Color.red == Color.blue, Color.red != .orange)
let soft = Color.red.opacity(0.5)
print(soft == Color.red.opacity(0.5), soft == .red, Color.red == soft)
let mixed = Color(red: 0.2, green: 0.4, blue: 0.6)
print(mixed == Color(red: 0.2, green: 0.4, blue: 0.6), mixed == .blue)
let theme = Theme(tint: .blue, accents: [.red, .green], fallback: nil)
print(theme == Theme(tint: .blue, accents: [.red, .green], fallback: nil))
print(theme == Theme(tint: .blue, accents: [.red], fallback: .gray))
var set: Set<Donut> = Set(donuts)
set.insert(Donut(id: 0, name: "Classic", color: .brown))
print(set.count)
let picked: Color? = .pink
print(picked == .pink, picked == nil)
