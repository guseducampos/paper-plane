import SwiftUI
import Capabilities

func first<Location>(_ items: [Location]) -> Location? {
    items.first
}
print(first([1, 2]) ?? 0)
