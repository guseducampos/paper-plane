import SwiftUI

enum Shape: Encodable {
    case circle(Double)
    case square(Double)
}

let data = try? JSONEncoder().encode([Shape.circle(1)])
print(data?.count ?? 0)
