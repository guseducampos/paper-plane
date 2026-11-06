import Charts
import SwiftUI

struct ContentView: View {
    let values = [3, 7, 4, 9, 6]
    let label = "Step"

    var body: some View {
        VStack {
            Chart {
                ForEach(values.indices, id: \.self) { index in
                    AreaMark(x: .value(label, index), y: .value("Value", values[index]))
                        .opacity(0.4)
                    PointMark(x: .value(label, index), y: .value("Value", values[index]))
                        .symbolSize(60)
                }
            }
            .chartLegend(.hidden)
            .frame(width: 280, height: 140)
            Chart {
                BarMark(xStart: .value("Start", 1), xEnd: .value("End", 4.5), y: .value("Task", "Design"))
                BarMark(xStart: .value("Start", 3.5), xEnd: .value("End", 8), y: .value("Task", "Build"))
                    .cornerRadius(6)
                    .foregroundStyle(.orange)
                RectangleMark(x: .value("Day", 6), y: .value("Task", "Build"))
                    .foregroundStyle(.green)
            }
            .chartXAxis(.hidden)
            .frame(width: 280, height: 120)
        }
        .padding()
    }
}
