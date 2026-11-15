import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let month: String
    let amount: Double
}

struct Point {
    let name: String
    let value: Int
}

struct ContentView: View {
    let sales = [Sale(id: 1, month: "Jan", amount: 3), Sale(id: 2, month: "Feb", amount: 5), Sale(id: 3, month: "Mar", amount: 2)]
    let points = [Point(name: "a", value: 4), Point(name: "b", value: 1), Point(name: "c", value: 3)]

    var body: some View {
        VStack {
            Chart(sales) { sale in
                BarMark(x: .value("Month", sale.month), y: .value("Amount", sale.amount))
                    .foregroundStyle(by: .value("Month", sale.month))
            }
            .frame(height: 120)
            Chart(points, id: \.name) { point in
                LineMark(x: .value("Name", point.name), y: .value("Value", point.value))
                PointMark(x: .value("Name", point.name), y: .value("Value", point.value))
            }
            .frame(height: 120)
            Chart {
                ForEach(points, id: \.name) { point in
                    LineMark(x: .value("Name", point.name), y: .value("Value", point.value))
                    PointMark(x: .value("Name", point.name), y: .value("Value", point.value))
                }
            }
            .frame(height: 120)
        }
        .padding()
    }
}
