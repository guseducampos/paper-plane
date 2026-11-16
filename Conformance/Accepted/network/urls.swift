import SwiftUI

let base = URL(string: "https://api.example.com/v1")!
print(base.absoluteString, base.host ?? "none")
let posts = base.appending(path: "posts")
print(posts.absoluteString)
let spaced = base.appending(path: "a b/c")
print(spaced.absoluteString)
let query = posts.appending(queryItems: [URLQueryItem(name: "page", value: "2"), URLQueryItem(name: "q", value: "a&b c"), URLQueryItem(name: "flag", value: nil)])
print(query.absoluteString)
print(URL(string: "") == nil, URL(string: "not a url")?.host ?? "no host", URL(string: "https://Example.COM:8080/x?y#z")?.host ?? "none")
var request = URLRequest(url: posts)
print(request.httpMethod ?? "nil", request.url?.absoluteString ?? "nil", request.httpBody == nil)
request.httpMethod = "POST"
request.httpBody = Data("{}".utf8)
request.setValue("application/json", forHTTPHeaderField: "Content-Type")
print(request.httpMethod ?? "nil", request.httpBody?.count ?? -1)
