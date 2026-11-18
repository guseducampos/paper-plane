import SwiftUI

struct Card<Content: View>: View {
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
            Card(title: "One") {
                Text("First line")
                Text("Second line").foregroundStyle(.secondary)
            }
            Card(title: "Two") {
                HStack {
                    Image(systemName: "star.fill")
                    Text("Starred")
                }
            }
        }
        .frame(width: 240)
    }
}
