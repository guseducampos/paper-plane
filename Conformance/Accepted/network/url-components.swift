import SwiftUI

var components = URLComponents(string: "https://api.example.com/v1/search")!
print(components.scheme ?? "none", components.host ?? "none", components.path)
print(components.queryItems == nil)
components.queryItems = [
    URLQueryItem(name: "q", value: "swift charts"),
    URLQueryItem(name: "sort", value: "stars"),
    URLQueryItem(name: "flag", value: nil),
    URLQueryItem(name: "symbols", value: "a&b=c/d?é"),
]
print(components.url?.absoluteString ?? "no url")
print(components.string ?? "no string")
components.queryItems?.append(URLQueryItem(name: "page", value: "2"))
print(components.queryItems?.count ?? 0)
print(components.url?.host() ?? "no host")

var built = URLComponents()
print(built.url?.absoluteString ?? "no url", built.string ?? "no string")
built.scheme = "https"
built.host = "weather.example.org"
built.path = "/v1/forecast"
built.queryItems = [URLQueryItem(name: "latitude", value: String(38.72)), URLQueryItem(name: "longitude", value: String(-9.14))]
print(built.url?.absoluteString ?? "no url")
built.path = "relative"
print(built.url?.absoluteString ?? "no url")
built.path = "/with space/and%percent"
print(built.url?.absoluteString ?? "no url", built.path)
built.host = nil
built.scheme = nil
print(built.string ?? "no string")

let other = URLComponents(string: "not a url with spaces")
print(other == nil)
let relative = URLComponents(string: "/just/a/path")
print(relative?.host ?? "no host", relative?.path ?? "")

let base = URL(string: "https://www.Example.com:8080/a/b")!
print(base.host() ?? "none", base.host ?? "none")
print(base.appendingPathComponent("c d").absoluteString)
print(base.appendingPathComponent("e/f").absoluteString)
print(base.appendingPathComponent("q?x=1").absoluteString)
print(URL(string: "https://xn--caf-dma.example/")!.host() ?? "none")
print(URL(string: "https://user@%65xample.com/")!.host() ?? "none")
print(URL(string: "mailto:someone")!.host() ?? "none")
