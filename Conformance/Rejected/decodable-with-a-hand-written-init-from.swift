import SwiftUI

struct Item: Decodable {
    let id: Int

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
    }

    enum CodingKeys: String, CodingKey {
        case id
    }
}

print("made")
