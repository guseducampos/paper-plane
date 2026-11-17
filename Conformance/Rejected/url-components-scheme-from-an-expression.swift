import SwiftUI

let secure = true
var components = URLComponents()
components.scheme = secure ? "https" : "http"
print(components.string ?? "none")
