import Capabilities
import SwiftUI

@MainActor
func quote() async throws -> Data {
    try HostData.next("quote")
}
