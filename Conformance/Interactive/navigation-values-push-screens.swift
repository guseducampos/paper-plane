import SwiftUI

struct Recipe: Hashable, Identifiable {
    let id: Int
    let name: String
}

enum Topic: Hashable {
    case about
    case help
}

struct RecipeDetail: View {
    let recipe: Recipe
    @Environment(\.dismiss) private var dismiss
    @State private var servings = 1

    var body: some View {
        VStack(spacing: 6) {
            Text("\(recipe.name) for \(servings)")
            Button("More") { servings += 1 }
            Button("Back to list") { dismiss() }
            NavigationLink("Notes", value: "Notes on \(recipe.name)")
        }
        .padding()
        .navigationTitle(recipe.name)
        .onAppear { print("appear \(recipe.name)") }
        .onDisappear { print("disappear \(recipe.name)") }
    }
}

struct NumberView: View {
    let number: Int

    var body: some View {
        Text("Number \(number) doubled is \(number * 2)")
            .padding()
    }
}

struct NoteView: View {
    let note: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            Text(note)
            Button("Done") { dismiss() }
        }
        .padding()
    }
}

struct ContentView: View {
    let recipes = [Recipe(id: 1, name: "Soup"), Recipe(id: 2, name: "Salad")]

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                NavigationLink(recipes[0].name, value: recipes[0])
                NavigationLink(value: recipes[1]) {
                    Label(recipes[1].name, systemImage: "leaf")
                }
                NavigationLink("About", value: Topic.about)
                NavigationLink(value: 7) {
                    Text("Seven")
                }
            }
            .padding()
            .navigationDestination(for: Recipe.self) { recipe in
                RecipeDetail(recipe: recipe)
            }
            .navigationDestination(for: Topic.self) { topic in
                Text(topic == .about ? "About this app" : "Help")
                    .padding()
            }
            .navigationDestination(for: Int.self) { number in
                NumberView(number: number)
            }
            .navigationDestination(for: String.self) { note in
                NoteView(note: note)
            }
        }
    }
}
