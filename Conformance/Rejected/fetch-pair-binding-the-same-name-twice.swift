import SwiftUI

@MainActor
func load() async {
    let url = URL(string: "https://example.com")!
    if let (data, data) = try? await URLSession.shared.data(from: url) {
        print("loaded")
    }
}
