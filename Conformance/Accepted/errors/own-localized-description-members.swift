import SwiftUI

struct APIError: Error {
    let message: String
    var localizedDescription: String { message }
}

struct StoredError: Error {
    let localizedDescription: String
}

enum Reason: Error {
    case offline, busy

    var localizedDescription: String {
        switch self {
        case .offline: return "Offline."
        case .busy: return "Busy."
        }
    }
}

let failure = APIError(message: "Server is down")
print(failure.localizedDescription)
do { throw failure } catch let error as APIError { print(error.localizedDescription) } catch { print("other") }
do { throw failure } catch { print(error.localizedDescription) }
print(StoredError(localizedDescription: "Stored.").localizedDescription)
do { throw StoredError(localizedDescription: "Stored.") } catch { print(error.localizedDescription) }
print(Reason.busy.localizedDescription)
do { throw Reason.busy } catch { print(error.localizedDescription) }
