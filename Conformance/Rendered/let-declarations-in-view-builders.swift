import SwiftUI

struct ContentView: View {
    let items = [3, 1, 4, 1, 5]
    let showDetails = true

    @ViewBuilder
    var summary: some View {
        let largest = items.reduce(0) { $0 > $1 ? $0 : $1 }
        Text("Largest \(largest)")
    }

    var body: some View {
        let total = items.reduce(0) { $0 + $1 }
        VStack(alignment: .leading) {
            let label = "Total \(total)"
            Text(label)
            let count: Int = items.count
            Text("Count \(count)")
            if showDetails {
                let average = Double(total) / Double(count)
                Text("Average \(average, specifier: "%.1f")")
            }
            summary
        }
        .padding()
    }
}
