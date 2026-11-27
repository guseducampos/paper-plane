import SwiftUI

enum LoadError: Error {
    case offline
}

struct Item: Decodable {
    let name: String
}

print(LoadError.offline.localizedDescription)
print(URLError(.timedOut).localizedDescription)
print(CancellationError().localizedDescription)
do {
    _ = try JSONDecoder().decode(Item.self, from: Data("{}".utf8))
} catch {
    print(error.localizedDescription)
}

struct ContentView: View {
    var body: some View {
        VStack {
            Text(LoadError.offline.localizedDescription)
            Text(URLError(.badURL).localizedDescription)
        }
        .padding()
    }
}
