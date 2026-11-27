import SwiftUI

enum LoadError: Error {
    case offline
}

do {
    throw LoadError.offline
} catch {
    print(error.localizedDescription)
}
