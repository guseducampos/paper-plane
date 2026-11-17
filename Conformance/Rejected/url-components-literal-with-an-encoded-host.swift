import SwiftUI

let components = URLComponents(string: "https://ex%41mple.com/a")!
print(components.string ?? "none")
