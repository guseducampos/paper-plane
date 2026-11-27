import SwiftUI

@MainActor
func adopt(_ encoder: JSONEncoder) async -> Bool {
    try? await Task.sleep(for: .milliseconds(1))
    return true
}

@MainActor
func run() async {
    let made = JSONEncoder()
    made.keyEncodingStrategy = await adopt(made) ? .convertToSnakeCase : .useDefaultKeys
    print((try? made.encode(["someKey": 1]))?.count ?? 0)
}

await run()
