import SwiftUI

struct Item: Codable, Equatable {
    var name: String {
        didSet { print("name didSet", oldValue, name) }
    }
    var count = 0 {
        willSet { print("count willSet", newValue) }
    }
}

let json = Data("[{\"name\":\"a\",\"count\":2},{\"name\":\"b\",\"count\":3}]".utf8)
do {
    var items = try JSONDecoder().decode([Item].self, from: json)
    print("decoded", items.map(\.name))
    items[0].name = "c"
    items[1].count += 1
    print(items == [Item(name: "c", count: 2), Item(name: "b", count: 4)])
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    print(String(data: try encoder.encode(items), encoding: .utf8) ?? "")
} catch {
    print("failed")
}
