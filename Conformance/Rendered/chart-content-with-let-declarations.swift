import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let month: String
    let amount: Double
}

struct ContentView: View {
    let sales = [Sale(id: 1, month: "Jan", amount: 3), Sale(id: 2, month: "Feb", amount: 5), Sale(id: 3, month: "Mar", amount: 4)]

    var body: some View {
        Chart {
            let goal = 4.5
            ForEach(sales) { sale in
                let scaled = sale.amount * 2
                BarMark(x: .value("Month", sale.month), y: .value("Amount", scaled))
            }
            RuleMark(y: .value("Goal", goal * 2))
        }
        .frame(width: 300, height: 200)
    }
}
