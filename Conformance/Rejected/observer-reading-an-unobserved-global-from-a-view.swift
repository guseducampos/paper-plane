import SwiftUI

@MainActor
final class Cache {
    var hits = 0
}

let cache = Cache()

@Observable
@MainActor
final class Model {
    var query = "" {
        didSet {
            print(cache.hits)
        }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        Button("Search") { model.query = "a" }
    }
}
