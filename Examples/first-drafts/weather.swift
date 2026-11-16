import SwiftUI

struct Forecast: Decodable {
    let current: Current
    let hourly: Hourly
    let daily: Daily

    struct Current: Decodable {
        let temperature_2m: Double
        let apparent_temperature: Double
        let weather_code: Int
        let wind_speed_10m: Double
        let relative_humidity_2m: Int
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

func description(for code: Int) -> String {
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

@MainActor
@Observable
final class WeatherStore {
    var forecast: Forecast?
    var errorMessage: String?
    var isLoading = false
    let city = "Lisbon"

    func load() async {
        isLoading = true
        defer { isLoading = false }
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "38.72"),
            URLQueryItem(name: "longitude", value: "-9.14"),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,weather_code"),
            URLQueryItem(name: "forecast_days", value: "10"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        do {
            let (data, response) = try await URLSession.shared.data(from: components.url!)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            forecast = try JSONDecoder().decode(Forecast.self, from: data)
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load the forecast: \(error.localizedDescription)"
        }
    }
}

struct CurrentConditionsView: View {
    let city: String
    let current: Forecast.Current

    var body: some View {
        VStack(spacing: 4) {
            Text(city).font(.largeTitle)
            Text("\(Int(current.temperature_2m.rounded()))°")
                .font(.system(size: 80, weight: .thin))
            Text(description(for: current.weather_code)).font(.title3)
            Text("Feels like \(Int(current.apparent_temperature.rounded()))°")
                .foregroundStyle(.secondary)
            HStack(spacing: 20) {
                Label("\(current.wind_speed_10m, specifier: "%.0f") km/h", systemImage: "wind")
                Label("\(current.relative_humidity_2m)%", systemImage: "humidity")
            }
            .font(.callout)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }
}

struct HourlyView: View {
    let hourly: Forecast.Hourly

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(0..<min(24, hourly.time.count), id: \.self) { index in
                    VStack(spacing: 8) {
                        Text(index == 0 ? "Now" : String(hourly.time[index].suffix(5)))
                            .font(.caption)
                        Image(systemName: symbol(for: hourly.weather_code[index]))
                            .symbolRenderingMode(.multicolor)
                            .font(.title2)
                        Text("\(Int(hourly.temperature_2m[index].rounded()))°")
                    }
                }
            }
            .padding()
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct DailyView: View {
    let daily: Forecast.Daily

    var body: some View {
        VStack(alignment: .leading) {
            Label("10-Day Forecast", systemImage: "calendar")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(daily.time.indices, id: \.self) { index in
                Divider()
                HStack {
                    Text(index == 0 ? "Today" : String(daily.time[index].suffix(5)))
                        .frame(width: 60, alignment: .leading)
                    Image(systemName: symbol(for: daily.weather_code[index]))
                        .symbolRenderingMode(.multicolor)
                        .frame(width: 30)
                    Spacer()
                    Text("\(Int(daily.temperature_2m_min[index].rounded()))°").foregroundStyle(.secondary)
                    Capsule()
                        .fill(LinearGradient(colors: [.blue, .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 80, height: 4)
                    Text("\(Int(daily.temperature_2m_max[index].rounded()))°")
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ContentView: View {
    @State private var store = WeatherStore()

    var body: some View {
        ZStack {
            LinearGradient(colors: [.blue.opacity(0.6), .cyan.opacity(0.3)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if let forecast = store.forecast {
                ScrollView {
                    VStack(spacing: 16) {
                        CurrentConditionsView(city: store.city, current: forecast.current)
                        HourlyView(hourly: forecast.hourly)
                        DailyView(daily: forecast.daily)
                    }
                    .padding()
                }
            } else if let message = store.errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle").font(.largeTitle)
                    Text(message).multilineTextAlignment(.center)
                    Button("Retry") { Task { await store.load() } }
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .task { await store.load() }
    }
}
