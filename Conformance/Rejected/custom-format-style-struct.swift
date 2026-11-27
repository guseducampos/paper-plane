import SwiftUI
struct Shouting: FormatStyle {
    func format(_ value: String) -> String { value.uppercased() }
}
print("hi".formatted(Shouting()))
