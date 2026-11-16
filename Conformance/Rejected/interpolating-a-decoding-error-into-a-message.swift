import SwiftUI

struct Item: Decodable {
    let name: String
}

struct ContentView: View {
    @State private var message = ""

    var body: some View {
        Text(message)
            .onAppear {
                do {
                    _ = try JSONDecoder().decode(Item.self, from: Data("{}".utf8))
                } catch {
                    message = "Failed: \(error)"
                }
            }
    }
}
