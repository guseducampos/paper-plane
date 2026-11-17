import SwiftUI

let address = "https://example.com/a"
let components = URLComponents(string: address)
print(components?.host ?? "none")
