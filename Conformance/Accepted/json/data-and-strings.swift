import SwiftUI

let data = Data("héllo".utf8)
print(data.count)
print(String(data: data, encoding: .utf8) ?? "nil")
print(String(decoding: data, as: UTF8.self))
let empty = Data()
print(empty.count, empty.isEmpty, data.isEmpty)
if let other = "abc".data(using: .utf8) {
    print(other.count)
}
let copy = data
print(copy.count)
