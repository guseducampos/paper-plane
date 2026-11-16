import SwiftUI

let url = URL(string: "https://api.example.com/posts")!
let task = URLSession.shared.dataTask(with: url) { data, response, error in
    print(data?.count ?? 0)
}
task.resume()
