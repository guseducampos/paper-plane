import SwiftUI
import Charts

struct Reading: Identifiable {
    let id = UUID()
    let hour: Int
    let temperature: Double
    let city: String
}

struct ContentView: View {
    let readings: [Reading] = (0..<24).flatMap { hour in
        [
            Reading(hour: hour, temperature: 15 + 8 * sin(Double(hour) / 4), city: "Oslo"),
            Reading(hour: hour, temperature: 22 + 6 * sin(Double(hour) / 4), city: "Rome")
        ]
    }
    @State private var selectedHour: Int?

    var body: some View {
        VStack(alignment: .leading) {
            Text("Temperature").font(.headline)
            Chart {
                ForEach(readings) { r in
                    LineMark(
                        x: .value("Hour", r.hour),
                        y: .value("°C", r.temperature),
                        series: .value("City", r.city)
                    )
                    .foregroundStyle(by: .value("City", r.city))
                    .interpolationMethod(.catmullRom)
                }
                if let selectedHour {
                    RuleMark(x: .value("Selected", selectedHour))
                        .foregroundStyle(.gray.opacity(0.4))
                }
            }
            .chartXSelection(value: $selectedHour)
            .chartXScale(domain: 0...23)
            .frame(height: 260)
            if let selectedHour {
                Text("Hour \(selectedHour)")
            }
        }
        .padding()
    }
}
