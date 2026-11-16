import SwiftUI

let url = URL(string: "https://api.example.com/posts")!
let (bytes, _) = try await URLSession.shared.bytes(from: url)
print("made")
