import SwiftUI

struct DayForecast: Identifiable {
    let id: Int
    let day: String
    let icon: String
    let high: Int
    let low: Int
}

func temperatureColor(_ value: Int) -> Color {
    if value >= 23 { return .orange }
    if value >= 18 { return .yellow }
    return .blue
}

struct ContentView: View {
    let days = [
        DayForecast(id: 0, day: "Mon", icon: "sun.max.fill", high: 24, low: 15),
        DayForecast(id: 1, day: "Tue", icon: "cloud.sun.fill", high: 21, low: 14),
        DayForecast(id: 2, day: "Wed", icon: "cloud.rain.fill", high: 17, low: 12),
        DayForecast(id: 3, day: "Thu", icon: "cloud.bolt.fill", high: 16, low: 10),
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(days) { day in
                HStack {
                    Text(day.day)
                        .frame(width: 40, alignment: .leading)
                    Image(systemName: day.icon)
                        .foregroundStyle(temperatureColor(day.high))
                        .frame(width: 24)
                    Spacer()
                    Text("\(day.low)°")
                        .foregroundStyle(.secondary)
                    Capsule()
                        .fill(temperatureColor(day.high))
                        .frame(width: Double(day.high - day.low) * 8, height: 6)
                    Text("\(day.high)°")
                }
            }
        }
        .padding()
        .frame(width: 300)
    }
}
