import SwiftUI

let text = try String(contentsOf: URL(string: "https://api.example.com/posts")!, encoding: .utf8)
print(text.count)
