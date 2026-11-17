import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("Background")
                .padding()
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            Text("Tint")
                .padding(6)
                .background(.tint.opacity(0.3))
            Text("Secondary text")
                .foregroundStyle(.secondary.opacity(0.6))
            Circle()
                .fill(.tertiary.opacity(0.8))
                .frame(width: 30, height: 30)
            Rectangle()
                .fill(.background.secondary.opacity(0.9))
                .frame(width: 60, height: 20)
                .border(.separator.opacity(0.7), width: 2)
            Label("Tinted label", systemImage: "star")
                .foregroundStyle(.tint.opacity(0.5))
            Toggle("Toggle", isOn: .constant(true))
                .tint(Color.green.opacity(0.5))
        }
        .padding()
    }
}
