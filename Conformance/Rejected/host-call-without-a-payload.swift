import Capabilities
import SwiftUI

let reply = try await Host.call("book")
print(reply.count)
