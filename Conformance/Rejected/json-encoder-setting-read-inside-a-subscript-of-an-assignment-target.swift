import SwiftUI

var flags = [false]
let encoder = JSONEncoder()
flags[[encoder.keyEncodingStrategy].count - 1] = true
print(flags)
