import SwiftUI

struct Item: Encodable {
    let id: Int

    enum CodingKeys: String, CodingKey {
        case id
        case title
    }
}

print("made")
