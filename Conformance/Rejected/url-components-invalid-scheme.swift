import SwiftUI

var components = URLComponents()
components.scheme = "1http"
print(components.string ?? "none")
