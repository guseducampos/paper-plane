import SwiftUI

struct Recipe: Identifiable, Hashable {
    let id: Int
    let name: String
    let minutes: Int
    let ingredients: [String]
    let vegetarian: Bool
    let rating: Int
}

struct RatingView: View {
    let rating: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .foregroundStyle(star <= rating ? .yellow : .gray)
                    .font(.caption)
            }
        }
    }
}

struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(recipe.name).font(.headline)
                Spacer()
                RatingView(rating: recipe.rating)
            }
            HStack(spacing: 12) {
                Label("\(recipe.minutes) min", systemImage: "clock")
                if recipe.vegetarian {
                    Label("Vegetarian", systemImage: "leaf.fill")
                        .foregroundStyle(.green)
                }
            }
            .font(.caption)
            Text(recipe.ingredients.joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(10)
        .background(Color.gray.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct ContentView: View {
    @State private var search = ""
    @State private var onlyVegetarian = false
    let recipes = [
        Recipe(id: 1, name: "Pasta", minutes: 20, ingredients: ["Pasta", "Tomato", "Basil"], vegetarian: true, rating: 4),
        Recipe(id: 2, name: "Curry", minutes: 45, ingredients: ["Chicken", "Rice", "Spices"], vegetarian: false, rating: 5),
        Recipe(id: 3, name: "Salad", minutes: 10, ingredients: ["Lettuce", "Cucumber", "Feta"], vegetarian: true, rating: 3),
        Recipe(id: 4, name: "Tacos", minutes: 25, ingredients: ["Tortilla", "Beans", "Salsa"], vegetarian: true, rating: 4),
    ]

    var visible: [Recipe] {
        recipes
            .filter { !onlyVegetarian || $0.vegetarian }
            .filter { search.isEmpty || $0.name.lowercased().hasPrefix(search.lowercased()) }
            .sorted { $0.minutes < $1.minutes }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recipes").font(.title.bold())
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
            Toggle("Vegetarian only", isOn: $onlyVegetarian)
            Text("\(visible.count) recipes, quickest first")
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(visible) { recipe in
                RecipeCard(recipe: recipe)
            }
        }
        .padding()
        .frame(width: 340)
    }
}
