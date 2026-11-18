import Charts
import SwiftUI

struct Reading: Identifiable {
    let id: Int
    let value: Double
}

struct ContentView: View {
    let readings = [Reading(id: 2, value: 3), Reading(id: 5, value: 12), Reading(id: 8, value: 7)]
    let ceiling = 20.0

    var body: some View {
        VStack {
            Chart(readings) { reading in
                LineMark(x: .value("Hour", reading.id), y: .value("Value", reading.value))
            }
            .chartXScale(domain: 0...23)
            .chartYScale(domain: 0...ceiling)
            .frame(width: 260, height: 120)
            Chart(readings) { reading in
                BarMark(x: .value("Hour", reading.id), y: .value("Value", reading.value))
            }
            .chartYScale(domain: -5.5...(ceiling + 0.5))
            .chartXScale(domain: (readings.count - 3)...10)
            .frame(width: 260, height: 120)
        }
        .padding()
    }
}
