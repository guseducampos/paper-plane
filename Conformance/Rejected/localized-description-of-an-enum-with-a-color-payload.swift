import SwiftUI

enum PaintError: Error {
    case missing
    case unsupported(Color)
}

do {
    throw PaintError.unsupported(.red)
} catch {
    print(error.localizedDescription)
}
