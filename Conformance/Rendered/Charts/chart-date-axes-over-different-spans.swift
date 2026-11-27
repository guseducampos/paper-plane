import Charts
import SwiftUI

struct Point: Identifiable {
    let id: Int
    let date: Date
    let value: Double
}

struct ContentView: View {
    let base = Date(timeIntervalSince1970: 1_700_000_000)

    func points(step: Double, count: Int) -> [Point] {
        (0..<count).map { Point(id: $0, date: base.addingTimeInterval(Double($0) * step), value: Double(($0 * 3) % 4) + 1) }
    }

    func line(_ data: [Point]) -> some View {
        Chart(data) { point in
            LineMark(x: .value("Date", point.date), y: .value("Value", point.value))
        }
        .frame(height: 60)
    }

    var body: some View {
        VStack(spacing: 4) {
            line(points(step: 900, count: 40))
            line(points(step: 86_400, count: 25))
            line(points(step: 86_400 * 20, count: 12))
            line(points(step: 86_400 * 365, count: 9))
            line(points(step: 86_400 * 365 * 10, count: 4))
            line(points(step: 30, count: 30))
        }
        .padding()
        .frame(width: 320)
    }
}
