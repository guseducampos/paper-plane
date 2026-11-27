import SwiftUI

enum LoadError: LocalizedError {
    case offline
    case unknown

    var errorDescription: String? {
        switch self {
        case .offline: return "You are offline."
        case .unknown: return nil
        }
    }
}

do {
    throw LoadError.unknown
} catch {
    print(error.localizedDescription)
}
