import SwiftUI

struct Item: Decodable {
    let name: String
}

func decodeName(_ json: String) throws -> String {
    do {
        return try JSONDecoder().decode(Item.self, from: Data(json.utf8)).name
    } catch {
        throw error
    }
}

do {
    print(try decodeName("{}"))
} catch {
    print("Failed: \(error)")
}
