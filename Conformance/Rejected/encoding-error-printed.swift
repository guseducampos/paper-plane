import SwiftUI

do {
    _ = try JSONEncoder().encode([Double.nan])
} catch {
    print(error)
}
