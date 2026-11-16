import SwiftUI

enum LoadError: LocalizedError {
    case offline
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You are offline."
        case .badStatus(let code):
            return "The server answered \(code)."
        }
    }
}

struct FormError: LocalizedError {
    let field: String

    var errorDescription: String? {
        "Fill in \(field)."
    }
}

struct Picky: LocalizedError {
    var errorDescription: String? {
        if Bool.random() {
            return "heads"
        } else {
            return "heads"
        }
    }
}

func load(_ code: Int) throws -> String {
    if code == 0 { throw LoadError.offline }
    if code >= 400 { throw LoadError.badStatus(code) }
    if code == 1 { throw FormError(field: "name") }
    if code == 2 { throw CancellationError() }
    if code == 3 { throw Picky() }
    return "ok"
}

for code in [0, 404, 1, 2, 3, 200] {
    do {
        print(try load(code))
    } catch {
        print(error.localizedDescription)
    }
}
print(LoadError.badStatus(500).localizedDescription)
print(FormError(field: "email").localizedDescription)
print(CancellationError())
print(CancellationError().localizedDescription)
let failure: Error = LoadError.offline
print(failure.localizedDescription, failure)
