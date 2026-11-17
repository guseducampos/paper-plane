import SwiftUI

var components = URLComponents(string: "https://example.com/a")!
components.scheme?.append("!")
print(components.string ?? "none")
