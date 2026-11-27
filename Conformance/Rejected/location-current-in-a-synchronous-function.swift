import SwiftUI
import Capabilities

func latitude() throws -> Double {
    try await Location.current().coordinate.latitude
}
print(try latitude())
