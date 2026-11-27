import SwiftUI

struct NewPost: Encodable {
    let title: String
    let draft: Bool
}

struct Tag: Codable, Equatable {
    let name: String
    let uses: Int
}

@MainActor
final class Client {
    var sent = 0

    func send<Body: Encodable>(_ body: Body) async throws -> String {
        sent += 1
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(body)
        return String(decoding: data, as: UTF8.self)
    }
}

func encoded<T: Encodable>(_ value: T) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    return try encoder.encode(value)
}

func roundTrip<T: Codable>(_ value: T) throws -> T {
    try JSONDecoder().decode(T.self, from: try encoded(value))
}

func both<First: Encodable, Second: Encodable>(_ first: First, _ second: Second) throws -> Int {
    let firstSize = try encoded(first).count
    let secondSize = try encoded(second).count
    return firstSize + secondSize
}

@MainActor
func run() async {
    let client = Client()
    do {
        print(try await client.send(NewPost(title: "hello", draft: true)))
        print(try await client.send([Tag(name: "a", uses: 1)]))
        print(try await client.send(["k": 2]))
        print(client.sent)
        print(String(decoding: try encoded(Tag(name: "b", uses: 2)), as: UTF8.self))
        print(String(decoding: try encoded([1, 2, 3]), as: UTF8.self))
        print(try roundTrip(Tag(name: "c", uses: 3)) == Tag(name: "c", uses: 3))
        print(try roundTrip([Tag(name: "d", uses: 4)]).count)
        print(try both(NewPost(title: "x", draft: false), 5))
        _ = try encoded([Double.nan])
    } catch EncodingError.invalidValue {
        print("invalidValue")
    } catch {
        print("other")
    }
}

await run()
