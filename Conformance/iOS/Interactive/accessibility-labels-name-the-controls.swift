import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 20) {
            Text("Count \(count)")
                .accessibilityLabel("Current count")
                .accessibilityValue("\(count)")
            Button {
                count += 1
                print("added", count)
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Add one")
            Button("Reset") {
                count = 0
                print("reset")
            }
            .accessibilityHint("Sets the count to zero")
            Image(systemName: "sparkles")
                .accessibilityHidden(true)
            Text("Section")
                .accessibilityAddTraits(.isHeader)
            Button("Hidden button") {
                count += 10
                print("hidden")
            }
            .accessibilityHidden(true)
            Button("Last") {
                print("last")
            }
        }
    }
}
