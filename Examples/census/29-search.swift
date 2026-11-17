import SwiftUI

struct Country: Identifiable, Decodable {
    var id: String { name.common }
    let name: Name
    let region: String
    let population: Int

    struct Name: Decodable {
        let common: String
    }
}

struct ContentView: View {
    @State private var countries: [Country] = []
    @State private var text = ""
    @State private var region = "All"
    @State private var loading = true

    var regions: [String] {
        ["All"] + Set(countries.map(\.region)).sorted()
    }

    var results: [Country] {
        countries
            .filter { region == "All" || $0.region == region }
            .filter { text.isEmpty || $0.name.common.localizedCaseInsensitiveContains(text) }
            .sorted { $0.name.common < $1.name.common }
    }

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    ProgressView()
                } else {
                    List(results) { country in
                        HStack {
                            Text(country.name.common)
                            Spacer()
                            Text(country.population.formatted(.number.notation(.compactName)))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $text, prompt: "Search countries")
            .navigationTitle("Countries")
            .toolbar {
                ToolbarItem {
                    Picker("Region", selection: $region) {
                        ForEach(regions, id: \.self) { Text($0) }
                    }
                }
            }
            .task {
                if let url = URL(string: "https://restcountries.com/v3.1/all?fields=name,region,population"),
                   let (data, _) = try? await URLSession.shared.data(from: url),
                   let decoded = try? JSONDecoder().decode([Country].self, from: data) {
                    countries = decoded
                }
                loading = false
            }
        }
    }
}
