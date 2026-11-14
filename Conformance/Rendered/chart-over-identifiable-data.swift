import SwiftUI
import Charts

struct Sale: Identifiable {
    let id: Int
    let amount: Double
}

struct ContentView: View {
    let sales = [Sale(id: 1, amount: 3), Sale(id: 2, amount: 5)]
    var body: some View {
        Chart {
            ForEach(sales) { sale in
                BarMark(x: .value("Day", sale.id), y: .value("Amount", sale.amount))
            }
        }
        .frame(width: 300, height: 200)
    }
}
