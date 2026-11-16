import SwiftUI

struct Settings: Decodable {
    let displayName: String
    let extraValues: [String: Int]
}

let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase
do {
    let table = try decoder.decode([String: Int].self, from: Data("{\"first_name\": 1, \"last_name_here\": 2}".utf8))
    print(table.keys.sorted())
    let nested = try decoder.decode([String: [String: Int]].self, from: Data("{\"outer_key\": {\"inner_key\": 3}}".utf8))
    print(nested.keys.sorted(), nested["outer_key"]?.keys.sorted() ?? [])
    let settings = try decoder.decode(Settings.self, from: Data("{\"display_name\": \"a\", \"extra_values\": {\"some_key\": 4}}".utf8))
    print(settings.displayName, settings.extraValues.keys.sorted())
} catch {
    print("error", error.localizedDescription)
}
