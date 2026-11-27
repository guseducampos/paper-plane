import SwiftUI

let decoder = JSONDecoder()

struct ContentView: View {
    var body: some View {
        Button("Snake") { decoder.keyDecodingStrategy = .convertFromSnakeCase }
    }
}
