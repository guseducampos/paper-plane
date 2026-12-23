import Foundation

public final class HostDataFeed: HostDataProvider, @unchecked Sendable {
    private struct Waiter {
        let key: String
        let last: Data?
        let continuation: CheckedContinuation<Data, any Error>
    }

    private let lock = NSLock()
    private var values: [String: Data]
    private var waiters: [UUID: Waiter] = [:]
    private var cancelledBeforeWaiting: Set<UUID> = []

    public init(_ values: [String: Data] = [:]) {
        self.values = values
    }

    public convenience init(strings: [String: String]) {
        self.init(strings.mapValues { Data($0.utf8) })
    }

    public func update(_ key: String, to data: Data) {
        let ready = lock.withLock { () -> [Waiter] in
            values[key] = data
            let matching = waiters.filter { $0.value.key == key && $0.value.last != data }
            matching.keys.forEach { waiters[$0] = nil }
            return Array(matching.values)
        }
        ready.forEach { $0.continuation.resume(returning: data) }
    }

    public func update(_ key: String, to value: some Encodable) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        update(key, to: try encoder.encode(value))
    }

    public func value(forKey key: String) -> Data? {
        lock.withLock { values[key] }
    }

    public func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>? {
        value(forKey: key).map(Result.success) ?? .failure(.unavailable)
    }

    public func readData(forKey key: String) async throws -> Data {
        guard let data = value(forKey: key) else { throw HostCapabilityFailure.unavailable }
        return data
    }

    public func nextData(forKey key: String, after last: Data?) async throws -> Data {
        let id = UUID()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let immediate = lock.withLock { () -> Result<Data, any Error>? in
                    if cancelledBeforeWaiting.remove(id) != nil { return .failure(CancellationError()) }
                    if let current = values[key], current != last { return .success(current) }
                    waiters[id] = Waiter(key: key, last: last, continuation: continuation)
                    return nil
                }
                if let immediate { continuation.resume(with: immediate) }
            }
        } onCancel: {
            let waiter = lock.withLock { () -> Waiter? in
                if let waiter = waiters.removeValue(forKey: id) { return waiter }
                cancelledBeforeWaiting.insert(id)
                return nil
            }
            waiter?.continuation.resume(throwing: CancellationError())
        }
    }
}
