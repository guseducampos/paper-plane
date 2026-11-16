import SwiftUI

let formatter = DateFormatter()
formatter.dateStyle = .medium
print(formatter.string(from: Date(timeIntervalSince1970: 0)))
