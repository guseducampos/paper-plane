import SwiftUI

struct Page<Item: Decodable>: Codable {
    let items: [Item]
}

print("made")
