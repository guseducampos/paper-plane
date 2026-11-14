import Charts
import SwiftUI

struct Hour: Identifiable {
    let id: Int
    let label: String
    let temperature: Double
    let rain: Int
}

enum Condition {
    case sunny
    case cloudy
    case rainy(chance: Int)

    var icon: String {
        switch self {
        case .sunny: return "sun.max.fill"
        case .cloudy: return "cloud.fill"
        case .rainy: return "cloud.rain.fill"
        }
    }

    var summary: String {
        switch self {
        case .sunny: return "Clear skies"
        case .cloudy: return "Overcast"
        case .rainy(let chance): return "Rain likely, \(chance)%"
        }
    }
}

func hours() -> [Hour] {
    var result: [Hour] = []
    for index in 0..<8 {
        let hour = 9 + index * 2
        let temperature = 14.0 + Double((index * 7) % 9)
        result.append(Hour(id: index, label: "\(hour):00", temperature: temperature, rain: (index * 13) % 70))
    }
    return result
}

func condition(for hour: Hour) -> Condition {
    if hour.rain > 40 { return .rainy(chance: hour.rain) }
    if hour.temperature > 18 { return .sunny }
    return .cloudy
}

struct HourCell: View {
    let hour: Hour

    var body: some View {
        VStack(spacing: 4) {
            Text(hour.label).font(.caption2)
            Image(systemName: condition(for: hour).icon)
                .foregroundStyle(hour.rain > 40 ? .blue : .orange)
            Text("\(Int(hour.temperature))°").font(.caption.bold())
        }
        .frame(width: 40)
    }
}

struct ContentView: View {
    let forecast = hours()
    let city = "Lisbon"

    var now: Hour { forecast[0] }
    var high: Double { forecast.map { $0.temperature }.max() ?? 0 }
    var low: Double { forecast.map { $0.temperature }.min() ?? 0 }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(city).font(.title2)
                Text("\(Int(now.temperature))°")
                    .font(.system(size: 56, weight: .thin))
                Text(condition(for: now).summary)
                    .foregroundStyle(.secondary)
                Text("H: \(Int(high))°  L: \(Int(low))°")
                    .font(.footnote)
            }
            ScrollView(.horizontal) {
                HStack {
                    ForEach(forecast) { hour in
                        HourCell(hour: hour)
                    }
                }
            }
            Chart {
                ForEach(forecast) { hour in
                    LineMark(x: .value("Hour", hour.label), y: .value("Temp", hour.temperature))
                        .foregroundStyle(.orange)
                    AreaMark(x: .value("Hour", hour.label), y: .value("Rain", Double(hour.rain) / 5))
                        .foregroundStyle(.blue.opacity(0.2))
                }
            }
            .frame(height: 120)
        }
        .padding()
        .frame(width: 360)
    }
}
