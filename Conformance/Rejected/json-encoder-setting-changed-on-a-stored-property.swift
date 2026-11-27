import SwiftUI

struct Client {
    let encoder = JSONEncoder()
}

let client = Client()
client.encoder.outputFormatting = .sortedKeys
print("made")
