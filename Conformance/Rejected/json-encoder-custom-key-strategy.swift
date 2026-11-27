import SwiftUI

let encoder = JSONEncoder()
encoder.keyEncodingStrategy = .custom { keys in keys.last! }
print("made")
