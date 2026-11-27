import SwiftUI

do {
    _ = try JSONEncoder().encode([Double.nan])
} catch EncodingError.invalidValue(let value, let context) {
    print(context.codingPath.count, value is Double)
} catch {
    print("other")
}
