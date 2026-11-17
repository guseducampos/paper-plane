import SwiftUI

struct ContentView: View {
    let count = 3
    let summary = "Three items"

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "star.fill")
                .accessibilityLabel("Favorite")
                .accessibilityHint("Marks the item")
            Text("\(count) items")
                .accessibilityLabel(summary)
                .accessibilityValue("\(count)")
            Text("Header")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Button("Delete") { }
                .accessibilityAddTraits(.startsMediaSession)
                .accessibilityHint("Removes it")
            Image(systemName: "sparkles")
                .accessibilityHidden(true)
            Text("Shown")
                .accessibilityLabel("Shown", isEnabled: false)
        }
        .padding()
    }
}
