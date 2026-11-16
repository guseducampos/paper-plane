import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let month: String
    let total: Double
}

struct ContentView: View {
    let sales = [Sale(id: 1, month: "Jan", total: 12), Sale(id: 2, month: "Feb", total: 30), Sale(id: 3, month: "Mar", total: 21)]

    var body: some View {
        Chart(sales) {
            BarMark(x: .value("Month", $0.month), y: .value("Total", $0.total))
        }
        .frame(width: 240, height: 160)
        .padding()
    }
}
