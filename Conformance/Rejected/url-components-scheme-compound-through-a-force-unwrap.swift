import SwiftUI

var components = URLComponents(string: "https://example.com/a")!
components.scheme! += "x"
print(components.string ?? "none")
