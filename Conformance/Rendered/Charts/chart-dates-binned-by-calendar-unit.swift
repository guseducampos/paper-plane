import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let day: Date
    let amount: Double
}

struct ContentView: View {
    let start = Date(timeIntervalSince1970: 1_700_000_000)
    let dayLabel = "Day"

    func sales(every seconds: Double, count: Int) -> [Sale] {
        (0..<count).map { Sale(id: $0, day: start.addingTimeInterval(Double($0) * seconds), amount: Double(($0 * 5) % 7) + 2) }
    }

    var body: some View {
        VStack(spacing: 6) {
            Chart(sales(every: 86_400, count: 10)) { sale in
                BarMark(x: .value("Day", sale.day, unit: .day), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 86_400 * 9, count: 14)) { sale in
                BarMark(x: .value("Month", sale.day, unit: .month), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 86_400 * 3, count: 12)) { sale in
                BarMark(x: .value("Week", sale.day, unit: .weekOfYear), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 1_800, count: 12)) { sale in
                BarMark(x: .value("Hour", sale.day, unit: .hour), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 86_400 * 100, count: 12)) { sale in
                BarMark(x: .value("Year", sale.day, unit: .year), y: .value("Amount", sale.amount))
                LineMark(x: .value("Quarter", sale.day, unit: .quarter), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 20, count: 12)) { sale in
                BarMark(x: .value("Minute", sale.day, unit: .minute), y: .value("Amount", sale.amount))
                PointMark(x: .value("Second", sale.day, unit: .second), y: .value("Amount", sale.amount))
            }
            .frame(height: 70)
            Chart(sales(every: 86_400, count: 6)) { sale in
                BarMark(x: .value("Amount", sale.amount), y: .value(dayLabel, sale.day, unit: Calendar.Component.day))
            }
            .frame(height: 90)
        }
        .padding()
        .frame(width: 320)
    }
}
