import Charts
import SwiftUI

struct Sale {
    let month: String
    let amount: Double
}

struct ContentView: View {
    let sales = [Sale(month: "Jan", amount: 1)]

    var body: some View {
        Chart(sales, id: \.month) { sale in
            BarMark(x: .value("Month", sale.month), y: .value("Amount", sale.amount))
        }
    }
}
