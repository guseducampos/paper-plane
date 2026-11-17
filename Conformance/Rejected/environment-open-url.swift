import SwiftUI

struct ContentView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Open") { openURL(URL(string: "https://example.com")!) }
    }
}
