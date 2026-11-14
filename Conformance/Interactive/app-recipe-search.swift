import SwiftUI

struct Recipe: Identifiable {
    let id: Int
    let name: String
    let minutes: Int
    let vegetarian: Bool
}

struct ContentView: View {
    @State private var search = ""
    @State private var onlyVegetarian = false
    let recipes = [
        Recipe(id: 1, name: "Pasta", minutes: 20, vegetarian: true),
        Recipe(id: 2, name: "Curry", minutes: 45, vegetarian: false),
        Recipe(id: 3, name: "Pancakes", minutes: 15, vegetarian: true),
        Recipe(id: 4, name: "Paella", minutes: 60, vegetarian: false),
    ]

    var visible: [Recipe] {
        recipes
            .filter { !onlyVegetarian || $0.vegetarian }
            .filter { search.isEmpty || $0.name.lowercased().hasPrefix(search.lowercased()) }
            .sorted { $0.minutes < $1.minutes }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
            Toggle("Vegetarian only", isOn: $onlyVegetarian)
            Text("\(visible.count) matches")
                .font(.footnote)
            ForEach(visible) { recipe in
                HStack {
                    Text(recipe.name)
                    Spacer()
                    Text("\(recipe.minutes) min")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(width: 260)
    }
}
