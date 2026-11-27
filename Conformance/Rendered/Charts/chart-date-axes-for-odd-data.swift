import Charts
import SwiftUI

struct Point: Identifiable {
    let id: Int
    let date: Date
    let value: Double
}

struct ContentView: View {
    let base = Date(timeIntervalSince1970: 1_700_000_000)
    let empty: [Point] = []

    var single: [Point] { [Point(id: 0, date: base, value: 3)] }

    var unsorted: [Point] {
        [5, 1, 4, 0, 3, 2].map { Point(id: $0, date: base.addingTimeInterval(Double($0) * 86_400), value: Double($0 % 3) + 1) }
    }

    var duplicated: [Point] {
        (0..<6).map { Point(id: $0, date: base.addingTimeInterval(Double($0 / 2) * 86_400), value: Double($0) + 1) }
    }

    var farApart: [Point] {
        [
            Point(id: 0, date: Date(timeIntervalSince1970: 0), value: 1),
            Point(id: 1, date: Date(timeIntervalSince1970: 1_700_000_000), value: 2),
            Point(id: 2, date: Date(timeIntervalSince1970: 4_102_444_800), value: 3),
        ]
    }

    var body: some View {
        VStack(spacing: 4) {
            Chart(single) { point in
                PointMark(x: .value("Date", point.date), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(single) { point in
                BarMark(x: .value("Date", point.date, unit: .day), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(empty) { point in
                LineMark(x: .value("Date", point.date), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(unsorted) { point in
                LineMark(x: .value("Date", point.date), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(duplicated) { point in
                BarMark(x: .value("Date", point.date, unit: .day), y: .value("Value", point.value))
                PointMark(x: .value("Date", point.date), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(farApart) { point in
                LineMark(x: .value("Date", point.date), y: .value("Value", point.value))
            }
            .frame(height: 60)
            Chart(farApart) { point in
                BarMark(x: .value("Date", point.date, unit: .year), y: .value("Value", point.value))
            }
            .frame(height: 60)
        }
        .padding()
        .frame(width: 320)
    }
}
