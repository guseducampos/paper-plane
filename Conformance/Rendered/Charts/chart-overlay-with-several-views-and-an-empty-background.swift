import Charts
import SwiftUI

struct Reading: Identifiable {
    let id: Int
    let value: Double
}

struct ContentView: View {
    let readings = [Reading(id: 0, value: 2), Reading(id: 1, value: 5), Reading(id: 2, value: 3)]

    var body: some View {
        VStack {
            Chart(readings) { reading in
                BarMark(x: .value("Day", reading.id), y: .value("Value", reading.value))
            }
            .chartOverlay { _ in
                Text("top")
                Text("bottom")
                Circle().fill(.red).frame(width: 8, height: 8)
            }
            .chartBackground { _ in }
            .frame(width: 240, height: 140)
            Chart(readings) { reading in
                LineMark(x: .value("Day", reading.id), y: .value("Value", reading.value))
            }
            .chartBackground { _ in
                if readings.count > 2 {
                    Color.yellow.opacity(0.2)
                }
                Text("many")
            }
            .chartOverlay { _ in
                EmptyView()
            }
            .frame(width: 240, height: 140)
        }
        .padding()
    }
}
