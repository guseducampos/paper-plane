import SwiftUI

struct Fruit: Identifiable {
    let id: String
    let calories: Int
}

struct FruitCell: View {
    let fruit: Fruit

    var body: some View {
        VStack {
            Text(fruit.id)
            Text("\(fruit.calories) kcal")
                .font(.caption)
        }
        .frame(height: 50)
        .frame(maxWidth: .infinity)
        .background(Color.green.opacity(0.2))
    }
}

struct ContentView: View {
    private let fruits = (0..<4000).map { Fruit(id: "Fruit \($0)", calories: $0 * 3 % 200) }
    private let names = (0..<50).map { "Name \($0)" }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                Section("Fruits") {
                    ForEach(fruits) { fruit in
                        FruitCell(fruit: fruit)
                    }
                }
                Group {
                    ForEach(names, id: \.self) { name in
                        Text(name)
                    }
                }
            }
        }
        .frame(width: 360, height: 300)
    }
}
