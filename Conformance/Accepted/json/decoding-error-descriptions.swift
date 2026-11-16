import SwiftUI

struct Item: Decodable {
    let id: Int
}

for text in ["{}", "{\"id\": \"x\"}", "{\"id\": null}", "nope"] {
    do {
        _ = try JSONDecoder().decode(Item.self, from: Data(text.utf8))
    } catch {
        print(error.localizedDescription)
    }
}
