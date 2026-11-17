import SwiftUI

struct WrappedStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.title
            Label("Inner", systemImage: "star")
        }
    }
}

struct FramedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Button("Inner") {}
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Label("Outer", systemImage: "heart").labelStyle(WrappedStyle())
            Button("Outer") {}.buttonStyle(FramedButtonStyle())
        }
    }
}
