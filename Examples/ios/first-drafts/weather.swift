import SwiftUI

struct Forecast: Decodable {
    let current: Current
    let hourly: Hourly
    let daily: Daily

    struct Current: Decodable {
        let temperature2m: Double
        let apparentTemperature: Double
        let weatherCode: Int
        let windSpeed10m: Double
        let relativeHumidity2m: Int

        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case apparentTemperature = "apparent_temperature"
            case weatherCode = "weather_code"
            case windSpeed10m = "wind_speed_10m"
            case relativeHumidity2m = "relative_humidity_2m"
        }
    }

    struct Hourly: Decodable {
        let time: [String]
        let temperature2m: [Double]
        let weatherCode: [Int]

        enum CodingKeys: String, CodingKey {
            case time
            case temperature2m = "temperature_2m"
            case weatherCode = "weather_code"
        }
    }

    struct Daily: Decodable {
        let time: [String]
        let weatherCode: [Int]
        let temperature2mMax: [Double]
        let temperature2mMin: [Double]

        enum CodingKeys: String, CodingKey {
            case time
            case weatherCode = "weather_code"
            case temperature2mMax = "temperature_2m_max"
            case temperature2mMin = "temperature_2m_min"
        }
    }
}

enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    var id: String { rawValue }
    var symbol: String { self == .celsius ? "°C" : "°F" }
}

struct City: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let latitude: Double
    let longitude: Double
}

func symbol(for code: Int) -> String {
    switch code {
    case 0: "sun.max.fill"
    case 1, 2: "cloud.sun.fill"
    case 3: "cloud.fill"
    case 45, 48: "cloud.fog.fill"
    case 51...67: "cloud.rain.fill"
    case 71...77: "cloud.snow.fill"
    case 80...82: "cloud.heavyrain.fill"
    case 95...99: "cloud.bolt.rain.fill"
    default: "questionmark"
    }
}

func conditionName(for code: Int) -> String {
    switch code {
    case 0: "Clear"
    case 1, 2: "Partly Cloudy"
    case 3: "Overcast"
    case 45, 48: "Fog"
    case 51...67: "Rain"
    case 71...77: "Snow"
    case 80...82: "Showers"
    case 95...99: "Thunderstorm"
    default: "Unknown"
    }
}

@MainActor
@Observable
final class WeatherModel {
    let cities = [
        City(name: "Lisbon", latitude: 38.72, longitude: -9.14),
        City(name: "Reykjavik", latitude: 64.15, longitude: -21.94),
        City(name: "Nairobi", latitude: -1.29, longitude: 36.82),
    ]
    var selectedCity: City
    var unit: TemperatureUnit = .celsius
    var forecast: Forecast?
    var errorMessage: String?
    var isLoading = false

    init() {
        selectedCity = cities[0]
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.open-meteo.com"
        components.path = "/v1/forecast"
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(selectedCity.latitude)),
            URLQueryItem(name: "longitude", value: String(selectedCity.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "temperature_unit", value: unit.rawValue),
            URLQueryItem(name: "forecast_days", value: "10"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        guard let url = components.url else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            forecast = try JSONDecoder().decode(Forecast.self, from: data)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct CurrentConditionsView: View {
    let current: Forecast.Current
    let city: String
    let unit: TemperatureUnit

    var body: some View {
        VStack(spacing: 4) {
            Text(city)
                .font(.largeTitle)
            Text("\(Int(current.temperature2m.rounded()))°")
                .font(.system(size: 96, weight: .thin))
            Text(conditionName(for: current.weatherCode))
                .font(.title3)
            Text("Feels like \(Int(current.apparentTemperature.rounded()))\(unit.symbol)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 24) {
                Label("\(Int(current.windSpeed10m)) km/h", systemImage: "wind")
                Label("\(current.relativeHumidity2m)%", systemImage: "humidity")
            }
            .font(.footnote)
            .padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(.vertical)
    }
}

struct HourlyView: View {
    let hourly: Forecast.Hourly

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(0..<min(24, hourly.time.count), id: \.self) { index in
                    VStack(spacing: 8) {
                        Text(index == 0 ? "Now" : String(hourly.time[index].suffix(5)))
                            .font(.caption)
                        Image(systemName: symbol(for: hourly.weatherCode[index]))
                            .symbolRenderingMode(.multicolor)
                            .font(.title2)
                        Text("\(Int(hourly.temperature2m[index].rounded()))°")
                            .font(.callout.bold())
                    }
                }
            }
            .padding()
        }
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 16))
    }
}

struct DailyRow: View {
    let day: String
    let code: Int
    let low: Double
    let high: Double

    var body: some View {
        HStack {
            Text(day)
                .frame(width: 60, alignment: .leading)
            Image(systemName: symbol(for: code))
                .symbolRenderingMode(.multicolor)
                .frame(width: 30)
            Spacer()
            Text("\(Int(low.rounded()))°")
                .foregroundStyle(.secondary)
            Capsule()
                .fill(LinearGradient(colors: [.cyan, .orange], startPoint: .leading, endPoint: .trailing))
                .frame(width: 80, height: 4)
            Text("\(Int(high.rounded()))°")
        }
        .font(.body)
    }
}

struct ContentView: View {
    @State private var model = WeatherModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                if let forecast = model.forecast {
                    VStack(spacing: 16) {
                        CurrentConditionsView(current: forecast.current, city: model.selectedCity.name, unit: model.unit)
                        HourlyView(hourly: forecast.hourly)
                        VStack(alignment: .leading, spacing: 12) {
                            Label("10-Day Forecast", systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach(forecast.daily.time.indices, id: \.self) { index in
                                DailyRow(day: index == 0 ? "Today" : String(forecast.daily.time[index].suffix(5)), code: forecast.daily.weatherCode[index], low: forecast.daily.temperature2mMin[index], high: forecast.daily.temperature2mMax[index])
                                if index < forecast.daily.time.count - 1 {
                                    Divider()
                                }
                            }
                        }
                        .padding()
                        .background(.ultraThinMaterial, in: .rect(cornerRadius: 16))
                    }
                    .padding()
                } else if let message = model.errorMessage {
                    ContentUnavailableView("Weather Unavailable", systemImage: "cloud.slash", description: Text(message))
                        .foregroundStyle(.white)
                } else {
                    ProgressView()
                        .tint(.white)
                        .padding(.top, 200)
                }
            }
            .background(LinearGradient(colors: [.blue, .indigo], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            .refreshable {
                await model.load()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("City", selection: $model.selectedCity) {
                            ForEach(model.cities) { city in
                                Text(city.name).tag(city)
                            }
                        }
                    } label: {
                        Image(systemName: "list.bullet")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Unit", selection: $model.unit) {
                        ForEach(TemperatureUnit.allCases) { unit in
                            Text(unit.symbol).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .task(id: "\(model.selectedCity.name)-\(model.unit.rawValue)") {
                await model.load()
            }
        }
    }
}
