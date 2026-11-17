import SwiftUI

struct EmptyStyle: LabelStyle {
    func body(configuration: Configuration) -> some View {
        configuration.title
    }
}

struct ContentView: View {
    var body: some View {
        Label("A", systemImage: "star").labelStyle(EmptyStyle())
    }
}
