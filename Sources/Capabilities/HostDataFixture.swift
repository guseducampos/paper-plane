import Foundation

enum HostDataFixture {
    static let environmentKey = "PAPER_PLANE_HOST_DATA_FIXTURE"

    enum Answer: Equatable {
        case denied
        case unavailable
        case pending
        case values([String: [String]])
    }

    private struct Entry: Decodable {
        let values: [String]

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(String.self) {
                values = [value]
            } else {
                values = try container.decode([String].self)
            }
        }
    }

    @MainActor private static var delivered: [String: Int] = [:]

    static func parse(_ text: String) -> Answer? {
        switch text {
        case "denied": return .denied
        case "unavailable": return .unavailable
        case "pending": return .pending
        default: break
        }
        guard let entries = try? JSONDecoder().decode([String: Entry].self, from: Data(text.utf8)) else { return nil }
        let values = entries.mapValues(\.values)
        guard values.values.allSatisfy(changesWithEveryStep) else { return nil }
        return .values(values)
    }

    private static func changesWithEveryStep(_ values: [String]) -> Bool {
        !values.isEmpty && zip(values, values.dropFirst()).allSatisfy { $0 != $1 }
    }

    @MainActor
    static func read(_ key: String) async throws -> Data {
        let value = try await text(key)
        return Data(value.utf8)
    }

    @MainActor
    static func text(_ key: String) async throws -> String {
        let values = try await values(of: key)
        let index = delivered[key] ?? 0
        delivered[key] = index
        return values[index]
    }

    @MainActor
    static func next(_ key: String) async throws -> Data {
        let values = try await values(of: key)
        let index = delivered[key].map { $0 + 1 } ?? 0
        guard values.indices.contains(index) else { return try await waitForever() }
        delivered[key] = index
        return Data(values[index].utf8)
    }

    @MainActor
    private static func values(of key: String) async throws -> [String] {
        await Task.yield()
        try Task.checkCancellation()
        switch parse(ProcessInfo.processInfo.environment[environmentKey] ?? "denied") {
        case .denied?:
            throw HostData.Failure.denied
        case .unavailable?, nil:
            throw HostData.Failure.unavailable
        case .pending?:
            return try await waitForever()
        case .values(let entries)?:
            guard let found = entries[key] else { throw HostData.Failure.unavailable }
            return found
        }
    }

    private static func waitForever<Value>() async throws -> Value {
        try await Task.sleep(for: .seconds(86_400))
        throw HostData.Failure.unavailable
    }
}
