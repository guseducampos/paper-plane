import SwiftUI

struct ContentView: View {
    @State private var query = ""
    private let names = ["Ada", "Alan", "Grace", "Linus", "Barbara"]

    var body: some View {
        NavigationStack {
            List {
                ForEach(names.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) }, id: \.self) { name in
                    Text(name)
                }
            }
            .navigationTitle("People")
            .searchable(text: $query, prompt: "Find a person")
            .onSubmit(of: .search) { print("searched", query) }
        }
    }
}
