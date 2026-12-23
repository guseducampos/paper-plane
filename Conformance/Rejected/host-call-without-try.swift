import Capabilities
import SwiftUI

@MainActor
func book() async -> Data {
    await Host.call("book", payload: Data())
}
