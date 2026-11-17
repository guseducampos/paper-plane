import SwiftUI

struct Badge: View {
    let title: String

    func highlighted() -> some View {
        Text(title).foregroundStyle(.orange)
    }

    var body: some View {
        Text(title)
    }
}

extension View {
    func highlighted() -> some View {
        border(Color.red)
    }
}

struct ContentView: View {
    var body: some View {
        Badge(title: "New").highlighted()
    }
}
