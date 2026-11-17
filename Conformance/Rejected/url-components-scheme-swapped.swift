import SwiftUI

var components = URLComponents(string: "https://example.com/a")!
var other: String? = "bad scheme"
swap(&components.scheme, &other)
print(components.string ?? "none")
