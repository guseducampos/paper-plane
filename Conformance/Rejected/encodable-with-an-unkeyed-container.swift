import SwiftUI

struct Pair: Encodable {
    let first: Int
    let second: Int

    func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(first)
        try container.encode(second)
    }
}

print("made")
