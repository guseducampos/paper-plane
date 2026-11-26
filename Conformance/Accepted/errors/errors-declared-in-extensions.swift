import SwiftUI

enum LoadError {
    case missing(String)
    case offline
}

extension LoadError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .missing(let name): "missing \(name)"
        case .offline: "offline"
        }
    }
}

struct Failure {
    let code: Int
}

extension Failure: Error {}

func load(_ name: String) throws -> Int {
    if name.isEmpty { throw LoadError.offline }
    if name == "x" { throw Failure(code: 7) }
    if name == "y" { throw LoadError.missing(name) }
    return name.count
}

for name in ["abc", "", "x", "y"] {
    do {
        print(try load(name))
    } catch let failure as Failure {
        print("failure", failure.code)
    } catch let loadError as LoadError {
        print(loadError.localizedDescription)
    } catch {
        print("other")
    }
}
