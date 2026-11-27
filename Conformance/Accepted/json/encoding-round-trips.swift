import SwiftUI

enum Kind: String, Codable {
    case photo, video
}

struct Media: Codable, Equatable {
    let id: Int
    let kind: Kind
    let title: String
    let width: Int?
    let tags: [String]
    let extra: [String: String]
    let created: Date
    let link: URL?
}

struct Album: Codable {
    let name: String
    let items: [Media]
    let cover: Media?
}

let items = [
    Media(id: 1, kind: .photo, title: "Beach", width: 1024, tags: ["sea", "sun"], extra: ["camera": "x100", "lens": "23mm"], created: Date(timeIntervalSince1970: 1_700_000_000), link: URL(string: "https://example.com/1")),
    Media(id: 2, kind: .video, title: "Clip", width: nil, tags: [], extra: [:], created: Date(timeIntervalSince1970: 0), link: nil),
]
let album = Album(name: "Summer", items: items, cover: items[0])

func same(_ left: Album, _ right: Album) -> Bool {
    guard left.name == right.name, left.items.count == right.items.count, left.cover == right.cover else { return false }
    for index in left.items.indices where left.items[index] != right.items[index] {
        return false
    }
    return true
}

do {
    let plain = try JSONEncoder().encode(album)
    let decoded = try JSONDecoder().decode(Album.self, from: plain)
    print(same(decoded, album), decoded.items.count, decoded.cover?.title ?? "none")

    let sorted = JSONEncoder()
    sorted.outputFormatting = .sortedKeys
    let sortedData = try sorted.encode(album)
    print(plain.count == sortedData.count, sortedData.count)
    print(String(decoding: sortedData, as: UTF8.self))

    let snakeEncoder = JSONEncoder()
    snakeEncoder.keyEncodingStrategy = .convertToSnakeCase
    snakeEncoder.dateEncodingStrategy = .iso8601
    let snakeDecoder = JSONDecoder()
    snakeDecoder.keyDecodingStrategy = .convertFromSnakeCase
    snakeDecoder.dateDecodingStrategy = .iso8601
    let again = try snakeDecoder.decode(Album.self, from: try snakeEncoder.encode(album))
    print(same(again, album))

    let seconds = JSONEncoder()
    seconds.dateEncodingStrategy = .secondsSince1970
    let secondsDecoder = JSONDecoder()
    secondsDecoder.dateDecodingStrategy = .secondsSince1970
    let decodedItems = try secondsDecoder.decode([Media].self, from: try seconds.encode(items))
    print(decodedItems.count == items.count, decodedItems[0] == items[0], decodedItems[1] == items[1])

    let table = ["one": 1, "two": 2, "three": 3]
    let tableBack = try JSONDecoder().decode([String: Int].self, from: try JSONEncoder().encode(table))
    print(tableBack == table, tableBack.keys.sorted())

    var request = URLRequest(url: URL(string: "https://example.com/albums")!)
    request.httpMethod = "POST"
    request.httpBody = try sorted.encode(album.items[1])
    print(request.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? "no body")
    print(request.httpBody?.count ?? 0)
} catch {
    print("failed")
}
