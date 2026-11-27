import SwiftUI

struct Profile: Codable {
    let userID: Int
    let imageURL: String
    let _private: Bool
    let x2: Int
    let HTTPStatus: Int
    let metaData: [String: Int]
    let nested: [String: [String: String]]
}

let encoder = JSONEncoder()
encoder.outputFormatting = .sortedKeys
encoder.keyEncodingStrategy = .convertToSnakeCase
let profile = Profile(
    userID: 1, imageURL: "u", _private: true, x2: 2, HTTPStatus: 200,
    metaData: ["camelKey": 1, "snake_key": 2, "URLKey": 3],
    nested: ["outerKey": ["innerKey": "v"]]
)
do {
    let data = try encoder.encode(profile)
    print(String(decoding: data, as: UTF8.self))
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let back = try decoder.decode(Profile.self, from: data)
    print(back.userID, back.metaData.keys.sorted(), back.nested["outerKey"]?["innerKey"] ?? "none")
} catch {
    print("failed")
}
