import SwiftUI

let url = URL(string: "https://api.example.com/file")!
let (location, _) = try await URLSession.shared.download(from: url)
print(location.absoluteString)
