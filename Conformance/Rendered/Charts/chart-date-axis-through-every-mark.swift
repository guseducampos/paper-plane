import Charts
import SwiftUI

struct Reading: Identifiable {
    let id: Int
    let time: Date
    let value: Double
}

struct ContentView: View {
    let start = Date(timeIntervalSince1970: 1_700_000_000)

    var readings: [Reading] {
        (0..<8).map { Reading(id: $0, time: start.addingTimeInterval(Double($0) * 3_600), value: Double(($0 * 7) % 5) + 1) }
    }

    var body: some View {
        VStack(spacing: 8) {
            Chart(readings) { reading in
                LineMark(x: .value("Time", reading.time), y: .value("Value", reading.value))
                PointMark(x: .value("Time", reading.time), y: .value("Value", reading.value))
            }
            .frame(height: 90)
            Chart(readings) { reading in
                AreaMark(x: .value("Time", reading.time), y: .value("Value", reading.value))
                    .opacity(0.5)
                RuleMark(x: .value("Time", reading.time))
                    .foregroundStyle(.gray.opacity(0.3))
            }
            .frame(height: 90)
            Chart(readings) { reading in
                BarMark(x: .value("Time", reading.time), y: .value("Value", reading.value), width: .fixed(6))
                RectangleMark(x: .value("Time", reading.time), y: .value("Value", reading.value + 1), width: .fixed(4), height: .fixed(4))
                    .foregroundStyle(.red)
            }
            .frame(height: 90)
            Chart {
                BarMark(xStart: .value("Start", start), xEnd: .value("End", start.addingTimeInterval(7_200)), y: .value("Task", "Design"))
                BarMark(xStart: .value("Start", start.addingTimeInterval(5_400)), xEnd: .value("End", start.addingTimeInterval(14_400)), y: .value("Task", "Build"))
                RuleMark(x: .value("Now", start.addingTimeInterval(6_000)))
                    .foregroundStyle(.orange)
            }
            .frame(height: 90)
            Chart(readings) { reading in
                AreaMark(x: .value("Time", reading.time), yStart: .value("Low", reading.value - 1), yEnd: .value("High", reading.value + 1))
                    .opacity(0.4)
            }
            .frame(height: 90)
            Chart(readings) { reading in
                PointMark(x: .value("Value", reading.value), y: .value("Time", reading.time))
                RuleMark(y: .value("Time", start.addingTimeInterval(10_800)))
            }
            .frame(height: 120)
        }
        .padding()
        .frame(width: 320)
    }
}
