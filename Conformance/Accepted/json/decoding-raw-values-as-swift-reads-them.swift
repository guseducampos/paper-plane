import SwiftUI

enum Kind: String, Decodable {
    case `default`, custom
    case quoted = "say \"hi\""
    case tabbed = "a\tb"
}

enum Level: Int, Decodable {
    case low = 0x10
    case mid = 0b11
    case high = 1_000
    case next
}

struct Entry: Decodable {
    let kind: Kind
    let level: Level
    let name: String

    enum CodingKeys: String, CodingKey {
        case kind
        case level = "lev\u{65}l"
        case name
    }
}

func attempt(_ text: String) {
    do {
        let entry = try JSONDecoder().decode(Entry.self, from: Data(text.utf8))
        print(entry.kind == .default, entry.kind.rawValue, entry.level.rawValue, entry.name)
    } catch {
        print("failed", error.localizedDescription)
    }
}

attempt("{\"kind\": \"default\", \"level\": 16, \"name\": \"a\"}")
attempt("{\"kind\": \"say \\\"hi\\\"\", \"level\": 3, \"name\": \"b\"}")
attempt("{\"kind\": \"a\\tb\", \"level\": 1001, \"name\": \"c\"}")
attempt("{\"kind\": \"custom\", \"level\": 1000, \"name\": \"d\"}")
attempt("{\"kind\": \"`default`\", \"level\": 16, \"name\": \"e\"}")
