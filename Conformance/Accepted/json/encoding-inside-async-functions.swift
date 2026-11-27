import SwiftUI

struct Message: Codable {
    let id: Int
    let body: String
    let score: Double
}

@MainActor
func send(_ label: String, _ message: Message) async -> Int {
    do {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(message)
        try? await Task.sleep(for: .milliseconds(10))
        print(label, String(decoding: data, as: UTF8.self))
        return data.count
    } catch EncodingError.invalidValue {
        print(label, "invalidValue")
    } catch {
        print(label, "other")
    }
    return -1
}

@MainActor
func run() async {
    Task {
        let count = await send("task", Message(id: 3, body: "from a task", score: 1))
        print("task done", count)
    }
    try? await Task.sleep(for: .milliseconds(60))
    print(await send("first", Message(id: 1, body: "hello", score: 0.5)))
    print(await send("broken", Message(id: 2, body: "bad", score: Double.nan)))
    try? await Task.sleep(for: .milliseconds(100))
}

await run()
