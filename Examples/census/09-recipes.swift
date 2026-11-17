import SwiftUI

struct Recipe: Identifiable, Hashable {
    let id: Int
    let name: String
    let minutes: Int
    let ingredients: [String]
    let steps: [String]
}

struct RecipeDetail: View {
    let recipe: Recipe

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("\(recipe.minutes) min", systemImage: "clock")
                    .foregroundStyle(.secondary)
                Text("Ingredients").font(.headline)
                ForEach(recipe.ingredients, id: \.self) { item in
                    Text("• \(item)")
                }
                Text("Steps").font(.headline)
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top) {
                        Text("\(index + 1).").bold()
                        Text(step)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ContentView: View {
    let recipes = [
        Recipe(id: 1, name: "Pancakes", minutes: 20, ingredients: ["Flour", "Eggs", "Milk"], steps: ["Mix", "Fry", "Serve"]),
        Recipe(id: 2, name: "Pasta", minutes: 15, ingredients: ["Pasta", "Tomato", "Basil"], steps: ["Boil", "Sauce", "Combine"]),
        Recipe(id: 3, name: "Omelette", minutes: 8, ingredients: ["Eggs", "Cheese"], steps: ["Whisk", "Cook"])
    ]

    var body: some View {
        NavigationStack {
            List(recipes) { recipe in
                NavigationLink(value: recipe) {
                    VStack(alignment: .leading) {
                        Text(recipe.name).font(.headline)
                        Text("\(recipe.minutes) minutes").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Recipes")
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetail(recipe: recipe)
            }
        }
    }
}
