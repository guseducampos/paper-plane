import SwiftUI

@Observable
final class Theme {
    var prefix = "Entry"
    var accent = Color.orange
}

struct ThemedRow: View {
    @Environment(Theme.self) private var theme
    let number: Int

    var body: some View {
        Text("\(theme.prefix) \(number)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 30)
            .background(number % 2 == 0 ? theme.accent.opacity(0.3) : Color.clear)
    }
}

struct ContentView: View {
    @State private var theme = Theme()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<3000, id: \.self) { number in
                    ThemedRow(number: number)
                }
            }
        }
        .environment(theme)
        .frame(width: 300, height: 240)
    }
}
