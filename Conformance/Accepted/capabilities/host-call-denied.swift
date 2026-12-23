import Capabilities
import SwiftUI

do {
    let reply = try await Host.call("book_flight", payload: Data("{}".utf8))
    print("unexpected", reply.count)
} catch let error as HostFailure {
    print(error, error == .denied, error.localizedDescription)
} catch {
    print("other")
}

let quiet = try? await Host.call("book_flight", payload: Data("{}".utf8))
print(quiet == nil)
