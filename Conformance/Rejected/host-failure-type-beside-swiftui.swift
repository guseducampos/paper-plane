import Capabilities
import SwiftUI

do {
    try await Host.copy("total")
} catch let error as Host.Failure {
    print(error)
}
