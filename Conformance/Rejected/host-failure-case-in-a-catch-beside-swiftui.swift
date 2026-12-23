import Capabilities
import SwiftUI

do {
    try await Host.copy("total")
} catch Host.Failure.denied {
    print("denied")
}
