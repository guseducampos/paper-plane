import SwiftUI
import Charts

struct Total: Identifiable {
    let name: String
    let value: Double
    var id: String { name }
}

struct ContentView: View {
    let totals = [Total(name: "Home", value: 720), Total(name: "Food", value: 78.5), Total(name: "Fun", value: 38.5)]

    var body: some View {
        Chart(totals) { total in
            BarMark(x: .value("Category", total.name), y: .value("Total", total.value))
                .foregroundStyle(by: .value("Category", total.name))
                .cornerRadius(3)
        }
        .frame(width: 300, height: 180)
        .padding()
    }
}
