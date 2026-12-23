import Capabilities
import SwiftUI

let quote = try await HostData.next(key: "quote")
print(quote.count)
