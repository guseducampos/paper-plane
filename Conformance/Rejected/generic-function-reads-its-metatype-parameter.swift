import SwiftUI

func decode<T: Decodable>(_ type: T.Type, from json: String) throws -> T {
    try JSONDecoder().decode(type, from: Data(json.utf8))
}

print((try? decode(Int.self, from: "1")) ?? 0)
