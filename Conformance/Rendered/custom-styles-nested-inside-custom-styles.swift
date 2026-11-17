import SwiftUI

struct IconLastLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.title
            configuration.icon
        }
    }
}

struct FramedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        Label {
            configuration.title
        } icon: {
            configuration.icon
        }
        .labelStyle(IconLastLabelStyle())
        .padding(6)
        .border(Color.green)
    }
}

struct PaddedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(4)
            .background(Color.yellow)
    }
}

struct FramedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
        } label: {
            configuration.label.bold()
        }
        .buttonStyle(PaddedButtonStyle())
        .padding(6)
        .background(Color.blue)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Label("Hi", systemImage: "star")
                .labelStyle(FramedLabelStyle())
            Button("Tap") {}
                .buttonStyle(FramedButtonStyle())
            Label("Plain", systemImage: "leaf")
                .labelStyle(IconLastLabelStyle())
        }
        .padding()
    }
}
