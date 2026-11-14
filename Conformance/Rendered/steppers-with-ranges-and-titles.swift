import SwiftUI

struct ContentView: View {
    @State private var weight = 2.5
    @State private var count = 4
    let title = "Items"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stepper("Weight \(weight, specifier: "%.1f")", value: $weight, in: 0...10, step: 0.5)
            Stepper(value: $count, in: 0...10, step: 2) {
                Text("Count \(count)")
            }
            Stepper(title, value: $count, in: 0...10)
            Stepper(title, value: $weight)
            Stepper(value: $weight, in: 1.0...3.0) {
                Text("Bounded")
            }
        }
        .padding()
        .frame(width: 300)
    }
}
