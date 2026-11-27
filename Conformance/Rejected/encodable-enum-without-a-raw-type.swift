import SwiftUI

enum Kind: Encodable {
    case small
    case large
}

let data = try? JSONEncoder().encode([Kind.small])
print(data?.count ?? 0)
