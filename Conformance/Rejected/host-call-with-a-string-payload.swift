import Capabilities
import SwiftUI

let reply = try await Host.call("book", payload: "{}")
print(reply.count)
