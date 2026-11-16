import SwiftUI

let formatter = ISO8601DateFormatter()
print(formatter.string(from: Date(timeIntervalSince1970: 0)))
