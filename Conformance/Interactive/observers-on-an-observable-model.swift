import SwiftUI

@Observable
final class SearchModel {
    let all = ["Apple", "Banana", "Cherry", "Apricot"]
    var query = "" {
        didSet {
            print("query", oldValue, "->", query)
            filter()
        }
    }
    var matches: [String] = ["Apple", "Banana", "Cherry", "Apricot"]
    var favoritesOnly = false {
        willSet { print("favoritesOnly will be", newValue) }
        didSet { filter() }
    }
    var count = 0 {
        didSet {
            if count > 2 { count = 2 }
            print("count", count)
        }
    }

    func filter() {
        matches = all.filter { (query.isEmpty || $0.hasPrefix(query)) && (!favoritesOnly || $0.count > 5) }
    }
}

struct ContentView: View {
    @State private var model = SearchModel()

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading) {
            TextField("Search", text: $model.query)
            Toggle("Long names only", isOn: $model.favoritesOnly)
            Button("Add") { model.count += 1 }
            Button("Clear") { withAnimation { model.query = "" } }
            Text("Count \(model.count)")
            Text(model.matches.joined(separator: ", "))
        }
        .frame(width: 300)
    }
}
