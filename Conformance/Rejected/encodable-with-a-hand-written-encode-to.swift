import SwiftUI

struct Item: Encodable {
    let id: Int

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
    }

    enum CodingKeys: String, CodingKey {
        case id
    }
}

print("made")
