import Charts
import SwiftUI

struct Reading {
    let city: String
    let month: Int
    let degrees: Double
}

struct ContentView: View {
    let readings = [
        Reading(city: "Lima", month: 1, degrees: 24),
        Reading(city: "Lima", month: 2, degrees: 25.5),
        Reading(city: "Lima", month: 3, degrees: 23),
        Reading(city: "Oslo", month: 1, degrees: -4),
        Reading(city: "Oslo", month: 2, degrees: -2.5),
        Reading(city: "Oslo", month: 3, degrees: 3),
    ]

    var body: some View {
        Chart {
            ForEach(readings.indices, id: \.self) { index in
                LineMark(x: .value("Month", readings[index].month), y: .value("Degrees", readings[index].degrees))
                    .foregroundStyle(by: .value("City", readings[index].city))
                    .symbol(by: .value("City", readings[index].city))
                    .interpolationMethod(.catmullRom)
            }
        }
        .chartXAxisLabel("Month")
        .chartYAxisLabel("Degrees")
        .frame(width: 320, height: 220)
        .padding()
    }
}
