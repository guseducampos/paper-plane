import SwiftUI

var counts = [0, 0, 0]
let encoder = JSONEncoder()
counts[encoder.outputFormatting] = 1
print(counts)
