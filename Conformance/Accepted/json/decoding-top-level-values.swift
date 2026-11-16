import SwiftUI

let decoder = JSONDecoder()
do {
    let numbers = try decoder.decode([Int].self, from: Data("[1, 2, 3.0, -4]".utf8))
    print(numbers)
    let table = try decoder.decode([String: Int].self, from: Data("{\"b\": 2, \"a\": 1}".utf8))
    print(table.keys.sorted(), table["a"] ?? 0)
    let names = try decoder.decode([String].self, from: "[\"x\", \"\\u00e9\", \"😀\"]".data(using: .utf8)!)
    print(names, names.map(\.count))
    let nested = try decoder.decode([[Double]].self, from: Data("[[1.5], [], [2, 3]]".utf8))
    print(nested)
    let maybe = try decoder.decode([Int?].self, from: Data("[1, null, 3]".utf8))
    print(maybe.map { $0 ?? 0 })
    let flag = try decoder.decode(Bool.self, from: Data("true".utf8))
    let word = try decoder.decode(String.self, from: Data("\"hi\"".utf8))
    print(flag, word)
} catch {
    print("failed")
}
