import SwiftUI

struct Card<Extra, Content: View>: View {
    let extra: Extra
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            content()
        }
        .padding()
        .background(Color.yellow.opacity(0.3))
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Card(extra: 0, title: "One") {
                Text("First line")
                Text("Second line").foregroundStyle(.secondary)
            }
            Card(extra: 0, title: "Two") {
                HStack {
                    Image(systemName: "star.fill")
                    Text("Starred")
                }
            }
        }
        .frame(width: 240)
    }
}
