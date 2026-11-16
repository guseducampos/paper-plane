import SwiftUI

struct ContentView: View {
    @State private var query = ""
    let countries = ["Brazil", "Canada", "Chile", "Denmark"]

    var filtered: [String] {
        query.isEmpty ? countries : countries.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(filtered, id: \.self) { country in
                    Text(country)
                }
            }
            .padding()
            .navigationTitle("Countries")
            .searchable(text: $query, prompt: "Search countries")
        }
    }
}
