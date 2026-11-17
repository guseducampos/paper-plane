import SwiftUI

struct CountingStyle: LabelStyle {
    @State private var count = 0

    func makeBody(configuration: Configuration) -> some View {
        configuration.title
    }
}

struct ContentView: View {
    var body: some View {
        Label("A", systemImage: "star").labelStyle(CountingStyle())
    }
}
