import SwiftUI

struct Item: Decodable {
    let id: Int
    let name: String
    let tags: [String]?
}

@MainActor
func load(_ label: String, _ text: String) async -> Int {
    do {
        let items = try JSONDecoder().decode([Item].self, from: Data(text.utf8))
        for item in items {
            print(label, item.id, item.name, item.tags ?? [])
        }
        return items.count
    } catch DecodingError.keyNotFound {
        print(label, "keyNotFound")
    } catch {
        print(label, "other", error.localizedDescription)
    }
    return -1
}

@MainActor
func both() async {
    Task {
        let count = await load("task", "[{\"id\": 3, \"name\": \"c\"}]")
        print("task done", count)
    }
    let first = await load("valid", "[{\"id\": 1, \"name\": \"a\", \"tags\": [\"x\", \"y\"]}, {\"id\": 2, \"name\": \"b\"}]")
    print("between", first)
    print(await load("missing", "[{\"id\": 1}]"))
    print(await load("broken", "[{\"id\": 1, "))
    try? await Task.sleep(for: .milliseconds(200))
}

await both()
let nested = try? JSONDecoder().decode([[Int]].self, from: Data("[[1, 2], [3]]".utf8))
print(nested ?? [])
