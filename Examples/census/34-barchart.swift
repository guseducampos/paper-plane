import SwiftUI
import Charts

struct Sale: Identifiable {
    let id = UUID()
    let month: String
    let product: String
    let units: Int
}

struct ContentView: View {
    let sales: [Sale] = {
        let months = ["Jan", "Feb", "Mar", "Apr", "May"]
        let products = ["Widget", "Gadget"]
        var result: [Sale] = []
        for (i, m) in months.enumerated() {
            for (j, p) in products.enumerated() {
                result.append(Sale(month: m, product: p, units: 20 + i * 5 + j * 12))
            }
        }
        return result
    }()
    @State private var stacked = true

    var body: some View {
        VStack(alignment: .leading) {
            Text("Units sold").font(.title2).bold()
            Toggle("Stacked", isOn: $stacked)
            Chart(sales) { sale in
                BarMark(
                    x: .value("Month", sale.month),
                    y: .value("Units", sale.units),
                    stacking: stacked ? .standard : .unstacked
                )
                .foregroundStyle(by: .value("Product", sale.product))
            }
            .chartLegend(position: .bottom)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 280)
        }
        .padding()
    }
}
