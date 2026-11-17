import SwiftUI

let components = URLComponents(string: "https://example.com/a%2Fb%41")!
print(components.string ?? "none")
