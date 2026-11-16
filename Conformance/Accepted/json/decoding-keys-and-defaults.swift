import SwiftUI

struct Photo: Decodable, Identifiable {
    let id = UUID()
    let title: String
    let downloadURL: String
    var likes = 0
    let caption: String?

    enum CodingKeys: String, CodingKey {
        case title
        case downloadURL = "download_url"
        case caption
    }
}

struct Weather: Decodable {
    let temperatureHigh: Double
    let windSpeed: Double
    let temperature2m: Double?
    let observedAt: Date
}

struct Event: Decodable {
    let name: String
    let start: Date
}

struct Settings: Decodable {
    var volume = 5
    let theme: String
}

do {
    let photos = try JSONDecoder().decode([Photo].self, from: Data("[{\"title\": \"t\", \"download_url\": \"https://x\", \"likes\": 9}]".utf8))
    print(photos[0].title, photos[0].downloadURL, photos[0].likes, photos[0].caption ?? "none", photos[0].id != photos[0].id)

    let snake = JSONDecoder()
    snake.keyDecodingStrategy = .convertFromSnakeCase
    snake.dateDecodingStrategy = .secondsSince1970
    let weather = try snake.decode(Weather.self, from: Data("{\"temperature_high\": 12.5, \"wind_speed\": 3, \"temperature_2m\": 1, \"observed_at\": 1700000000}".utf8))
    print(weather.temperatureHigh, weather.windSpeed, weather.temperature2m ?? -1, weather.observedAt.timeIntervalSince1970)

    let iso = JSONDecoder()
    iso.dateDecodingStrategy = .iso8601
    let event = try iso.decode(Event.self, from: Data("{\"name\": \"launch\", \"start\": \"2023-11-14T22:13:20Z\"}".utf8))
    print(event.name, event.start.timeIntervalSince1970)

    let plain = try JSONDecoder().decode(Event.self, from: Data("{\"name\": \"ref\", \"start\": 86400}".utf8))
    print(plain.start.timeIntervalSinceReferenceDate)

    let settings = try JSONDecoder().decode(Settings.self, from: Data("{\"volume\": 7, \"theme\": \"dark\"}".utf8))
    print(settings.volume, settings.theme)
} catch {
    print("failed")
}

do {
    _ = try JSONDecoder().decode(Settings.self, from: Data("{\"theme\": \"dark\"}".utf8))
    print("default used")
} catch DecodingError.keyNotFound {
    print("var with a default is still required")
} catch {
    print("other")
}
