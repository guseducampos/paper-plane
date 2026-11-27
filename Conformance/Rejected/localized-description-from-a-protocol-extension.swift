import SwiftUI

protocol Describing {}

extension Describing {
    var localizedDescription: String { "from the protocol" }
}

struct LoadError: Error, Describing {}

print(LoadError().localizedDescription)
do {
    throw LoadError()
} catch {
    print(error.localizedDescription)
}
