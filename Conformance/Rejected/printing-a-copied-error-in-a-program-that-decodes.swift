import SwiftUI

enum AppError: Error {
    case empty
}

struct Item: Decodable {
    let name: String
}

func validate(_ text: String) throws {
    if text.isEmpty { throw AppError.empty }
}

print((try? JSONDecoder().decode(Item.self, from: Data("{}".utf8)))?.name ?? "none")

do {
    try validate("")
} catch {
    let saved = error
    print(saved)
}
