import SwiftUI

let formatter = DateFormatter()
let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .formatted(formatter)
print("made")
