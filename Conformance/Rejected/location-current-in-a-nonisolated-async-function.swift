import SwiftUI
import Capabilities

func latitude() async throws -> Double {
    try await Location.current().coordinate.latitude
}
print(try await latitude())
