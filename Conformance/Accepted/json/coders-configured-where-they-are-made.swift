import SwiftUI

struct Event: Codable {
    let eventName: String
    let startsAt: Date
}

let sharedEncoder: JSONEncoder = {
    let made = JSONEncoder()
    made.outputFormatting = [.sortedKeys]
    made.dateEncodingStrategy = .iso8601
    made.keyEncodingStrategy = .convertToSnakeCase
    return made
}()

let sharedDecoder: JSONDecoder = {
    let made = JSONDecoder()
    made.dateDecodingStrategy = .iso8601
    made.keyDecodingStrategy = .convertFromSnakeCase
    return made
}()

struct Client {
    let decoder: JSONDecoder = {
        let made = JSONDecoder()
        made.dateDecodingStrategy = .secondsSince1970
        return made
    }()

    func body(for event: Event) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(event)
    }
}

func roundTrip(_ event: Event) throws -> Event {
    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(Event.self, from: try encoder.encode(event))
}

@MainActor
func send(_ event: Event) async -> String {
    do {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try? await Task.sleep(for: .milliseconds(5))
        encoder.dateEncodingStrategy = .millisecondsSince1970
        return String(decoding: try encoder.encode(event), as: UTF8.self)
    } catch {
        return "failed"
    }
}

let event = Event(eventName: "launch", startsAt: Date(timeIntervalSince1970: 1_700_000_000))
do {
    let shared = try sharedEncoder.encode(event)
    print(String(decoding: shared, as: UTF8.self))
    print(try sharedDecoder.decode(Event.self, from: shared).startsAt.timeIntervalSince1970)
    let client = Client()
    let body = try client.body(for: event)
    print(String(decoding: body, as: UTF8.self))
    print(try client.decoder.decode(Event.self, from: body).eventName)
    print(try roundTrip(event).eventName)
    print(await send(event))
} catch {
    print("failed")
}
