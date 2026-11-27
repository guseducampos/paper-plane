import SwiftUI

let encoder = JSONEncoder()
let first = try? encoder.encode([1])
encoder.outputFormatting = .prettyPrinted
print(first?.count ?? 0)
