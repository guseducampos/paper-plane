import SwiftUI

struct Reading: Encodable {
    let value: Float
}

let data = try? JSONEncoder().encode(Reading(value: 1.5))
print(data?.count ?? 0)
