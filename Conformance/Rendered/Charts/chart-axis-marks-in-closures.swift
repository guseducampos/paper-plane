import Charts
import SwiftUI

struct Point: Identifiable {
    let id: Int
    let value: Double
}

struct ContentView: View {
    let points = (0..<6).map { Point(id: $0, value: Double($0 * $0)) }

    var body: some View {
        VStack(spacing: 12) {
            Chart(points) { point in
                BarMark(x: .value("Day", point.id), y: .value("Value", point.value))
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 90)
            Chart(points) { point in
                LineMark(x: .value("Day", point.id), y: .value("Value", point.value))
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic) { _ in
                    AxisTick()
                    AxisValueLabel()
                }
            }
            .frame(height: 90)
            Chart(points) { point in
                PointMark(x: .value("Day", point.id), y: .value("Value", point.value))
            }
            .chartXAxis {
                AxisMarks(position: .top) { _ in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel()
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine()
                }
            }
            .frame(height: 90)
        }
        .padding()
        .frame(width: 300)
    }
}
