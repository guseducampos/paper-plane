import SwiftUI

struct ToggleRow: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Toggle("On", isOn: $isOn)
        }
        .frame(height: 30)
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \.self) { number in
                    ToggleRow(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
