import SwiftUI

struct Item: Codable {
    let id: Int

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(id)
    }
}

print("made")
