import SwiftUI

let request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
let (data, _) = try await URLSession.shared.upload(for: request, from: Data("{}".utf8))
print(data.count)
