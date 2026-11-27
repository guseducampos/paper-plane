import SwiftUI

struct Item: Decodable {
    let id: Int
}

func encoded<T: Encodable>(_ value: T) throws -> Data {
    try JSONEncoder().encode(value)
}

print((try? encoded(Item(id: 1)))?.count ?? 0)
