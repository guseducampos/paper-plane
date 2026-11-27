import SwiftUI

struct LoadError: LocalizedError {
    var errorDescription: String?
    var failureReason: String?
}

do {
    throw LoadError(errorDescription: nil, failureReason: "The disk is full.")
} catch {
    print(error.localizedDescription)
}
