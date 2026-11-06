import Charts
import SwiftUI

struct Sale {
    let month: String
    let amount: Double
}

struct ContentView: View {
    let sales = [Sale(month: "Jan", amount: 12), Sale(month: "Feb", amount: 30), Sale(month: "Mar", amount: 22)]

    var body: some View {
        Chart {
            ForEach(sales, id: \.month) { sale in
                BarMark(x: .value("Month", sale.month), y: .value("Amount", sale.amount))
                    .foregroundStyle(.blue)
            }
            RuleMark(y: .value("Goal", 25))
                .foregroundStyle(.red)
        }
        .frame(width: 300, height: 200)
        .padding()
    }
}
