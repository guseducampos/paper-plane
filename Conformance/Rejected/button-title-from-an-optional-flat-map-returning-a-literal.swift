import SwiftUI

struct ContentView: View {
    @State private var name: String? = "Ada"

    var body: some View {
        Button(name.flatMap { $0.isEmpty ? nil : "Greet \($0)" } ?? "Greet") {
            name = nil
        }
    }
}
