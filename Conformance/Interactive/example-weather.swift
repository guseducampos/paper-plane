import SwiftUI

struct Forecast: Decodable {
    let current: Current
    let hourly: Hourly
    let daily: Daily
}

struct Current: Decodable {
    let temperature_2m: Double
    let apparent_temperature: Double
    let weather_code: Int
    let wind_speed_10m: Double
    let humidity: Int

    enum CodingKeys: String, CodingKey {
        case temperature_2m, apparent_temperature, weather_code, wind_speed_10m
        case humidity = "relative_humidity_2m"
    }
}

struct Hourly: Decodable {
    let time: [String]
    let temperature_2m: [Double]
    let weather_code: [Int]
}

struct Daily: Decodable {
    let time: [String]
    let temperature_2m_max: [Double]
    let temperature_2m_min: [Double]
    let weather_code: [Int]
}

func symbol(for code: Int) -> String {
    switch code {
    case 0: return "sun.max.fill"
    case 1, 2: return "cloud.sun.fill"
    case 3: return "cloud.fill"
    case 45, 48: return "cloud.fog.fill"
    case 51...67: return "cloud.rain.fill"
    case 71...77: return "cloud.snow.fill"
    case 80...82: return "cloud.heavyrain.fill"
    case 95...99: return "cloud.bolt.rain.fill"
    default: return "questionmark"
    }
}

func conditions(for code: Int) -> String {
    switch code {
    case 0: return "Clear"
    case 1, 2: return "Partly Cloudy"
    case 3: return "Overcast"
    case 45, 48: return "Fog"
    case 51...67: return "Rain"
    case 71...77: return "Snow"
    case 80...82: return "Showers"
    case 95...99: return "Thunderstorm"
    default: return "Unknown"
    }
}

func degrees(_ value: Double) -> String {
    "\(Int(value.rounded()))°"
}

let forecastJSON = """
{"current": {"temperature_2m": 17.4, "apparent_temperature": 16.8, "weather_code": 2, "wind_speed_10m": 12.6, "relative_humidity_2m": 71}, "hourly": {"time": ["2026-11-16T00:00", "2026-11-16T01:00", "2026-11-16T02:00", "2026-11-16T03:00", "2026-11-16T04:00", "2026-11-16T05:00", "2026-11-16T06:00", "2026-11-16T07:00", "2026-11-16T08:00", "2026-11-16T09:00", "2026-11-16T10:00", "2026-11-16T11:00", "2026-11-16T12:00", "2026-11-16T13:00", "2026-11-16T14:00", "2026-11-16T15:00", "2026-11-16T16:00", "2026-11-16T17:00", "2026-11-16T18:00", "2026-11-16T19:00", "2026-11-16T20:00", "2026-11-16T21:00", "2026-11-16T22:00", "2026-11-16T23:00"], "temperature_2m": [10.0, 10.1, 10.5, 11.2, 12.0, 13.0, 14.0, 15.0, 16.0, 16.8, 17.5, 17.9, 18.0, 17.9, 17.5, 16.8, 16.0, 15.0, 14.0, 13.0, 12.0, 11.2, 10.5, 10.1], "weather_code": [0, 0, 1, 1, 2, 2, 3, 3, 3, 61, 61, 63, 3, 2, 1, 1, 0, 0, 0, 1, 2, 3, 3, 45]}, "daily": {"time": ["2026-11-16", "2026-11-17", "2026-11-18", "2026-11-19", "2026-11-20", "2026-11-21", "2026-11-22", "2026-11-23", "2026-11-24", "2026-11-25"], "temperature_2m_max": [19.5, 18.2, 17.0, 16.4, 18.8, 20.1, 21.0, 19.4, 17.7, 16.9], "temperature_2m_min": [11.2, 10.8, 10.1, 9.6, 10.5, 12.0, 12.9, 11.8, 10.4, 9.9], "weather_code": [1, 61, 63, 3, 2, 0, 0, 80, 95, 3]}}
"""

@MainActor
func fetchForecast() async throws -> Forecast {
    return try JSONDecoder().decode(Forecast.self, from: Data(forecastJSON.utf8))
}

func degrees(_ value: Double, fahrenheit: Bool) -> String {
    degrees(fahrenheit ? value * 9 / 5 + 32 : value)
}

struct CurrentConditionsView: View {
    let city: String
    let current: Current
    let fahrenheit: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(city).font(.largeTitle)
            Text(degrees(current.temperature_2m, fahrenheit: fahrenheit))
                .font(.system(size: 80, weight: .thin))
            Text(conditions(for: current.weather_code)).font(.title3)
            Text("Feels like \(degrees(current.apparent_temperature, fahrenheit: fahrenheit))")
                .foregroundStyle(.secondary)
            HStack(spacing: 20) {
                Label("\(Int(current.wind_speed_10m.rounded())) km/h", systemImage: "wind")
                Label("\(current.humidity)%", systemImage: "humidity")
            }
            .font(.callout)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }
}

struct HourlyView: View {
    let hourly: Hourly
    let fahrenheit: Bool

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(0..<min(24, hourly.time.count), id: \.self) { index in
                    VStack(spacing: 8) {
                        Text(index == 0 ? "Now" : String(hourly.time[index].suffix(5)))
                            .font(.caption)
                            .fixedSize()
                        Image(systemName: symbol(for: hourly.weather_code[index]))
                            .font(.title2)
                        Text(degrees(hourly.temperature_2m[index], fahrenheit: fahrenheit))
                    }
                }
            }
            .padding()
        }
        .background(.white.opacity(0.25), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct DailyView: View {
    let daily: Daily
    let fahrenheit: Bool

    var body: some View {
        VStack(alignment: .leading) {
            Label("10-Day Forecast", systemImage: "calendar")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(0..<daily.time.count, id: \.self) { index in
                Divider()
                HStack {
                    Text(index == 0 ? "Today" : String(daily.time[index].suffix(5)))
                        .frame(width: 60, alignment: .leading)
                    Image(systemName: symbol(for: daily.weather_code[index]))
                        .frame(width: 30)
                    Spacer()
                    Text(degrees(daily.temperature_2m_min[index], fahrenheit: fahrenheit)).foregroundStyle(.secondary)
                    Capsule()
                        .fill(LinearGradient(colors: [.blue, .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 80, height: 4)
                    Text(degrees(daily.temperature_2m_max[index], fahrenheit: fahrenheit))
                }
            }
        }
        .padding()
        .background(.white.opacity(0.25), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ContentView: View {
    @State private var forecast: Forecast?
    @State private var errorMessage: String?
    @State private var fahrenheit = false
    let city = "Lisbon"

    var body: some View {
        ZStack {
            LinearGradient(colors: [.blue.opacity(0.6), .cyan.opacity(0.3)], startPoint: .top, endPoint: .bottom)
            if let forecast {
                ScrollView {
                    VStack(spacing: 16) {
                        HStack {
                            Spacer()
                            Button(fahrenheit ? "Show °C" : "Show °F") { fahrenheit.toggle() }
                        }
                        CurrentConditionsView(city: city, current: forecast.current, fahrenheit: fahrenheit)
                        HourlyView(hourly: forecast.hourly, fahrenheit: fahrenheit)
                        DailyView(daily: forecast.daily, fahrenheit: fahrenheit)
                    }
                    .padding()
                }
            } else if let errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle").font(.largeTitle)
                    Text(errorMessage).multilineTextAlignment(.center)
                    Button("Retry") {
                        Task { await load() }
                    }
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .task { await load() }
        .frame(width: 480, height: 720)
    }

    func load() async {
        do {
            forecast = try await fetchForecast()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load the forecast. Check your connection, or allow api.open-meteo.com for this program."
        }
    }
}
