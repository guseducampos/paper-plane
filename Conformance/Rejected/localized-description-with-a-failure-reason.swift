import SwiftUI

enum LoadError: LocalizedError {
    case offline

    var failureReason: String? { "The network is down." }
}

do {
    throw LoadError.offline
} catch {
    print(error.localizedDescription)
}
