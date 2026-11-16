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

@MainActor
func fetchForecast() async throws -> Forecast {
    let base = URL(string: "https://api.open-meteo.com/v1/forecast")!
    let url = base.appending(queryItems: [
        URLQueryItem(name: "latitude", value: "38.72"),
        URLQueryItem(name: "longitude", value: "-9.14"),
        URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m"),
        URLQueryItem(name: "hourly", value: "temperature_2m,weather_code"),
        URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,weather_code"),
        URLQueryItem(name: "forecast_days", value: "10"),
        URLQueryItem(name: "timezone", value: "auto"),
    ])
    let (data, response) = try await URLSession.shared.data(from: url)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
        throw URLError(.badServerResponse)
    }
    return try JSONDecoder().decode(Forecast.self, from: data)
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
