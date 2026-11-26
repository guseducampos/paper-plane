import SwiftUI

struct Fruit {
    let name: String
    let count: Int
}

extension Fruit: Identifiable {
    var id: String { name }
}

enum Size {
    case small, large
}

extension Size: CaseIterable {}

struct Captioned {
    let caption: String
}

extension Captioned: ViewModifier {
    func body(content: Content) -> some View {
        content
        Text(caption).font(.caption)
    }
}

struct Row {
    let fruit: Fruit
}

extension Row: View {
    var body: some View {
        Text(fruit.name)
        Text("\(fruit.count)")
    }
}

struct ContentView: View {
    let fruits = [Fruit(name: "Apple", count: 3), Fruit(name: "Pear", count: 1)]

    var body: some View {
        VStack {
            ForEach(fruits) { fruit in
                HStack {
                    Row(fruit: fruit)
                }
            }
            ForEach(Size.allCases, id: \.self) { size in
                Text(size == .small ? "small" : "large")
            }
            Text("caption").modifier(Captioned(caption: "below"))
        }
        .padding()
    }
}
