import SwiftUI

struct ContentView: View {
    @State private var name: String?

    var body: some View {
        VStack {
            Text("\(name ?? "none")")
            Button("Set") { name = "set" }
        }
    }
}
