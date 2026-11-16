import SwiftUI

struct ContentView: View {
    @State private var text = ""

    var body: some View {
        Text(text)
            .task {
                let url = URL(string: "https://example.com")!
                if let (data, _) = try? await URLSession.shared.data(from: url) {
                    text = String(decoding: data, as: UTF8.self)
                }
            }
    }
}
