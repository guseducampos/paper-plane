import Charts
import SwiftUI

struct Point: Identifiable {
    let id: Int
    let value: Double
}

struct ContentView: View {
    let points = (0..<12).map { Point(id: $0, value: Double(($0 * 7) % 10)) }
    @State private var selectedHour: Int? = 6
    @State private var selectedLevel: Double?

    var body: some View {
        VStack {
            Chart {
                ForEach(points) { point in
                    LineMark(x: .value("Hour", point.id), y: .value("Level", point.value))
                }
                if let selectedHour {
                    RuleMark(x: .value("Selected", selectedHour)).foregroundStyle(.red)
                }
            }
            .chartXSelection(value: $selectedHour)
            .chartYSelection(value: $selectedLevel)
            .chartXScale(domain: 0...11)
            .frame(width: 260, height: 140)
            if let selectedHour {
                Text("Hour \(selectedHour)")
            } else {
                Text("None")
            }
            Text(selectedLevel == nil ? "No level" : "Level")
        }
        .padding()
    }
}
