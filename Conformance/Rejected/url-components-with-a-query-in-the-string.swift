import SwiftUI

let components = URLComponents(string: "https://example.com/a?b=c")
print(components?.queryItems?.count ?? 0)
