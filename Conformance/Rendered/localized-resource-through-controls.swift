import SwiftUI

struct ContentView: View {
    let title: LocalizedStringResource = "Stored **title**"
    let count = 2
    @State private var level = 1

    var counted: LocalizedStringResource { "Items: \(count)" }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(title) {}
            GroupBox(counted) { Text("inside") }
            ProgressView(counted, value: 0.5)
            Stepper(title, value: $level, in: 0...3)
            Text("badge").badge(counted)
            Text("help").help(title)
            Text("label").accessibilityLabel(counted)
        }
        .padding()
        .frame(width: 260)
    }
}
