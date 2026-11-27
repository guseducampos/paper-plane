import SwiftUI

let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .custom { date, encoder in
    var container = encoder.singleValueContainer()
    try container.encode(date.timeIntervalSince1970)
}
let data = try? encoder.encode([Date(timeIntervalSince1970: 0)])
print(data?.count ?? 0)
