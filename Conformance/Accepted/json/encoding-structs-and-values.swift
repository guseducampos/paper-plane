import SwiftUI

enum Status: String, Codable {
    case active
    case archived = "is-archived"
}

enum Priority: Int, Encodable {
    case low = 1
    case high = 10
}

struct Address: Codable {
    let street: String
    let zip: String?
}

struct Person: Codable {
    let id: UUID
    let name: String
    let age: Int
    let height: Double
    let isMember: Bool
    let joined: Date
    let homepage: URL
    let status: Status
    let nickname: String?
    let address: Address
    let tags: [String]
    let scores: [String: Int]
    let previous: [Address]
}

struct TodoItem: Encodable {
    let title: String
    let priority: Priority
    let done: Bool
    let notes: [String?]
    let rating: Double?
}

let encoder = JSONEncoder()
encoder.outputFormatting = .sortedKeys

func show(_ data: Data) {
    print(String(data: data, encoding: .utf8) ?? "not utf8")
}

do {
    let person = Person(
        id: UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!,
        name: "Ada",
        age: 36,
        height: 1.65,
        isMember: true,
        joined: Date(timeIntervalSince1970: 1_700_000_000),
        homepage: URL(string: "https://example.com/ada?tab=1")!,
        status: .archived,
        nickname: nil,
        address: Address(street: "1 Main St", zip: nil),
        tags: ["math", "engines"],
        scores: ["b": 2, "a": 1, "c": 3],
        previous: [Address(street: "Old Rd", zip: "12345")]
    )
    show(try encoder.encode(person))
    show(try encoder.encode(TodoItem(title: "write", priority: .high, done: false, notes: ["a", nil], rating: nil)))
    show(try encoder.encode(TodoItem(title: "read", priority: .low, done: true, notes: [], rating: 4.5)))
    show(try encoder.encode([Status.active, .archived]))
    show(try encoder.encode(["z": [1, 2], "y": []]))
    show(try encoder.encode([Address(street: "a", zip: "1"), Address(street: "b", zip: nil)]))
    show(try encoder.encode(42))
    show(try encoder.encode("text"))
    show(try encoder.encode(true))
    show(try encoder.encode(2.5))
    show(try encoder.encode([1.0, 2.0]))
    let gaps: [Int?] = [1, nil, 3]
    show(try encoder.encode(gaps))
    let flags: [[String: Bool]] = [["on": true], [:]]
    show(try encoder.encode(flags))
    let missing: Int? = nil
    show(try encoder.encode(missing))
    let present: Int? = 7
    show(try encoder.encode(present))
    show(try encoder.encode(Priority.high))
    show(try encoder.encode(Date(timeIntervalSinceReferenceDate: 0)))
    show(try encoder.encode(UUID(uuidString: "00000000-0000-0000-0000-000000000001")!))
    show(try encoder.encode(URL(string: "https://example.com/a/b")!))
    show(try JSONEncoder().encode([3, 2, 1]))
    show(try JSONEncoder().encode(Address(street: "only", zip: nil)))
    let data = try encoder.encode(person.address)
    print(data.count, data.isEmpty)
} catch {
    print("failed", error.localizedDescription)
}
