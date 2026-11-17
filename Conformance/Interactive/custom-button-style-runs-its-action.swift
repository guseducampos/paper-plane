import SwiftUI

struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(8)
            .background(configuration.isPressed ? Color.gray : Color.green, in: Capsule())
    }
}

struct CountLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.icon
            configuration.title
                .bold()
        }
    }
}

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Label("\(taps) taps", systemImage: "hand.tap")
                .labelStyle(CountLabelStyle())
            Button("Tap") {
                taps += 1
                print("tapped", taps)
            }
            .buttonStyle(PillButtonStyle())
        }
    }
}
