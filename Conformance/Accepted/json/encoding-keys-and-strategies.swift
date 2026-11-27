import SwiftUI

struct Photo: Codable {
    let id: Int
    let title: String
    let downloadURL: String
    var likes = 0
    let caption: String?
    let local = "kept local"

    enum CodingKeys: String, CodingKey {
        case title
        case id
        case downloadURL = "download_url"
        case caption
        case likes
    }
}

struct Names: Encodable {
    let simpleName: Int
    let myHTTPServer: Int
    let temperature2m: Int
    let urlValue: Int
    let URLValue2: Int
    let _privateValue: Int
    let alreadyLower: Int
    let a: Int
    let XMLHttpRequest: Int
    let tryAgain__Now: Int
}

struct Event: Codable {
    let name: String
    let start: Date
    let end: Date?
}

struct Label: Encodable {
    let text: String

    enum CodingKeys: CodingKey {
        case text
    }
}

let sorted = JSONEncoder()
sorted.outputFormatting = [.sortedKeys]

func show(_ data: Data) {
    print(String(decoding: data, as: UTF8.self))
}

do {
    show(try sorted.encode(Photo(id: 1, title: "Dunes", downloadURL: "https://x/1.jpg", likes: 9, caption: nil)))
    show(try sorted.encode(Label(text: "hi")))

    let snake = JSONEncoder()
    snake.outputFormatting = .sortedKeys
    snake.keyEncodingStrategy = .convertToSnakeCase
    show(try snake.encode(Names(simpleName: 1, myHTTPServer: 2, temperature2m: 3, urlValue: 4, URLValue2: 5, _privateValue: 6, alreadyLower: 7, a: 8, XMLHttpRequest: 9, tryAgain__Now: 10)))
    show(try snake.encode(["someKey": 1, "otherKey": 2]))
    show(try snake.encode(Photo(id: 2, title: "Snow", downloadURL: "d", caption: "c")))

    let event = Event(name: "launch", start: Date(timeIntervalSince1970: 1_700_000_000.25), end: nil)
    let withEnd = Event(name: "talk", start: Date(timeIntervalSince1970: 0), end: Date(timeIntervalSince1970: -1.5))

    let deferred = JSONEncoder()
    deferred.outputFormatting = .sortedKeys
    deferred.dateEncodingStrategy = .deferredToDate
    show(try deferred.encode(event))
    show(try deferred.encode(withEnd))

    let iso = JSONEncoder()
    iso.outputFormatting = .sortedKeys
    iso.dateEncodingStrategy = .iso8601
    show(try iso.encode(event))
    show(try iso.encode(withEnd))
    show(try iso.encode([Date(timeIntervalSince1970: 1_234_567_890)]))

    let seconds = JSONEncoder()
    seconds.outputFormatting = .sortedKeys
    seconds.dateEncodingStrategy = .secondsSince1970
    show(try seconds.encode(event))
    show(try seconds.encode(withEnd))

    let milliseconds = JSONEncoder()
    milliseconds.outputFormatting = .sortedKeys
    milliseconds.dateEncodingStrategy = .millisecondsSince1970
    show(try milliseconds.encode(event))
    show(try milliseconds.encode(withEnd))

    let pretty = JSONEncoder()
    pretty.outputFormatting = [.prettyPrinted, .sortedKeys]
    show(try pretty.encode(withEnd))
    show(try pretty.encode([[1, 2], []]))
    show(try pretty.encode(["empty": [String: Int](), "list": ["a": 1]]))
    show(try pretty.encode([String]()))

    let slashes = JSONEncoder()
    slashes.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    show(try slashes.encode(["path": "a/b/c", "url": "https://example.com/x"]))
    show(try sorted.encode(["path": "a/b/c"]))

    let all = JSONEncoder()
    all.outputFormatting = [.withoutEscapingSlashes, .prettyPrinted, .sortedKeys, .sortedKeys]
    show(try all.encode(Photo(id: 3, title: "a/b", downloadURL: "https://x/3.jpg", caption: "z")))

    let reset = JSONEncoder()
    reset.outputFormatting = .prettyPrinted
    reset.outputFormatting = []
    show(try reset.encode([1, 2]))
} catch {
    print("failed")
}
