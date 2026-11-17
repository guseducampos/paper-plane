import SwiftUI

let hosts = ["[", "[zz]", "[::1%en0]", "[::1]", "%zz", "", "a:b", "a/b", "café.example", "a b", "%41b", "a@b", "[::1", "%2e%2E", "x%20y"]
for host in hosts {
    var components = URLComponents()
    components.scheme = "https"
    components.host = host
    print(components.host ?? "nil", components.string ?? "no string", components.url?.absoluteString ?? "no url")
    if let read = components.host, read.isEmpty {
        print("empty host read")
    }
}

let paths = ["a?b", "//x", "%", "a#b", "%zz", "no-slash", "", "/%41", "/a;b", "/ü"]
for path in paths {
    var components = URLComponents()
    components.scheme = "https"
    components.host = "example.com"
    components.path = path
    print(components.path, components.string ?? "no string", components.url?.absoluteString ?? "no url")
    var hostless = URLComponents()
    hostless.path = path
    print(hostless.string ?? "no string", hostless.url?.absoluteString ?? "no url")
}
