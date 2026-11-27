import SwiftUI

enum LoadError: Error {
    case offline, server(Int)
    case timeout
    case refused(reason: String, retry: Bool)
}

let failure: (any Error)? = LoadError.server(3)
print(failure?.localizedDescription ?? "none")
let errors: [any Error] = [LoadError.offline, LoadError.server(1), LoadError.timeout, LoadError.refused(reason: "a", retry: true)]
for error in errors {
    print(error.localizedDescription)
}
print(LoadError.refused(reason: "b", retry: false).localizedDescription)
