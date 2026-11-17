import SwiftUI

struct WeatherResponse: Decodable {
    let current: Current
    let hourly: Hourly

    struct Current: Decodable {
        let temperature_2m: Double
        let wind_speed_10m: Double
    }

    struct Hourly: Decodable {
        let time: [String]
        let temperature_2m: [Double]
    }
}

struct ContentView: View {
    @State private var weather: WeatherResponse?
    @State private var errorMessage: String?
    @State private var isLoading = false

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=52.52&longitude=13.41&current=temperature_2m,wind_speed_10m&hourly=temperature_2m")!
            let (data, _) = try await URLSession.shared.data(from: url)
            weather = try JSONDecoder().decode(WeatherResponse.self, from: data)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Berlin").font(.title)
            if isLoading {
                ProgressView()
            } else if let weather {
                Text("\(Int(weather.current.temperature_2m))°")
                    .font(.system(size: 72, weight: .thin))
                Text("Wind \(weather.current.wind_speed_10m, specifier: "%.1f") km/h")
                List(Array(weather.hourly.temperature_2m.prefix(8).enumerated()), id: \.offset) { index, temp in
                    HStack {
                        Text(weather.hourly.time[index].suffix(5))
                        Spacer()
                        Text("\(temp, specifier: "%.1f")°")
                    }
                }
            } else if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button("Refresh") {
                Task { await load() }
            }
        }
        .padding()
        .task { await load() }
    }
}
