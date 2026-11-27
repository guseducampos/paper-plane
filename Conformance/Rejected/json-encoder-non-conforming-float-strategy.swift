import SwiftUI

let encoder = JSONEncoder()
encoder.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
let data = try? encoder.encode([Double.nan])
print(data?.count ?? 0)
