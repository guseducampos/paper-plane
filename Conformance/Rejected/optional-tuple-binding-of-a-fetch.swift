import SwiftUI

@MainActor func load() async {
    if let url = URL(string: "https://api.example.com/posts"), let (data, _) = try? await URLSession.shared.data(from: url) {
        print(data.count)
    }
}
