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
        (0..<4).map { Reading(id: $0, time: start.addingTimeInterval(Double($0) * 86_400), value: Double($0) + 2) }
    }

    var body: some View {
        VStack {
            Chart(readings) { reading in
                LineMark(x: .value("Day", reading.time), y: .value("Value", reading.value))
            }
            .chartXScale(domain: start...start.addingTimeInterval(86_400 * 10))
            .frame(height: 100)
            Chart(readings) { reading in
                BarMark(x: .value("Day", reading.time, unit: .day), y: .value("Value", reading.value))
            }
            .chartXScale(domain: start.addingTimeInterval(-86_400 * 2)...start.addingTimeInterval(86_400 * 5))
            .frame(height: 100)
            Chart(readings) { reading in
                PointMark(x: .value("Value", reading.value), y: .value("Day", reading.time))
            }
            .chartYScale(domain: start...start)
            .frame(height: 100)
            Chart(readings) { reading in
                LineMark(x: .value("Day", reading.time), y: .value("Value", reading.value))
            }
            .chartXScale(domain: Date(timeIntervalSince1970: 0)...Date(timeIntervalSince1970: 86_400 * 3_650))
            .frame(height: 100)
        }
        .padding()
        .frame(width: 320)
    }
}
