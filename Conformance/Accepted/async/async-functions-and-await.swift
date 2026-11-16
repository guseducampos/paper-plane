enum Fetch: Error {
    case missing(String)
}

@MainActor
func double(_ value: Int) async -> Int {
    print("doubling", value)
    return value * 2
}

@MainActor
func lookup(_ key: String) async throws -> Int {
    let base = await double(key.count)
    if key.isEmpty {
        throw Fetch.missing(key)
    }
    return base + 1
}

@MainActor
func total(_ keys: [String]) async -> Int {
    var sum = 0
    for key in keys {
        do {
            sum += try await lookup(key)
        } catch {
            print("skipped", error)
        }
    }
    return sum
}

print("start")
let value = await double(21)
print(value)
print(await total(["ab", "", "abc"]))
print((try? await lookup("")) ?? -1)
do {
    _ = try await lookup("")
} catch Fetch.missing(let key) {
    print("missing", key.isEmpty)
}
print("end")
