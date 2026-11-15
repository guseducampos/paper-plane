import SwiftUI

struct Badge: Equatable {
    let title: String
    let tint: Color
}

print(Badge(title: "a", tint: .red) == Badge(title: "a", tint: .red))
