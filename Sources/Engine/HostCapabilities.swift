import EngineVM
import Foundation

public enum HostCapabilityFailure: Error, Sendable, Equatable {
    case denied
    case unavailable
}

public protocol HostDataProvider: Sendable {
    func readData(forKey key: String) async throws -> Data
    func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>?
    func nextData(forKey key: String, after last: Data?) async throws -> Data
}

extension HostDataProvider {
    public func nextData(forKey key: String, after last: Data?) async throws -> Data {
        throw HostCapabilityFailure.unavailable
    }

    public func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>? {
        nil
    }
}

public struct HostDataLimits: Sendable, Equatable {
    public var maximumRequestsPerMinute = 60
    public var maximumConcurrentRequests = 8
    public var maximumBytes = 4 << 20
    public var timeout: Duration = .seconds(10)
    public var maximumConcurrentWaits = 8
    public var minimumUpdateInterval: Duration = .milliseconds(100)

    public init() {}
}

public struct HostDataAccess: Sendable {
    public let isGranted: Bool
    public let provider: (any HostDataProvider)?
    public var limits: HostDataLimits

    public static let none = HostDataAccess(isGranted: false, provider: nil)

    public init(isGranted: Bool, provider: (any HostDataProvider)?, limits: HostDataLimits = HostDataLimits()) {
        self.isGranted = isGranted
        self.provider = provider
        self.limits = limits
    }

    public static func granted(_ provider: any HostDataProvider, limits: HostDataLimits = HostDataLimits()) -> HostDataAccess {
        HostDataAccess(isGranted: true, provider: provider, limits: limits)
    }
}

private final class DeliveredSteps: @unchecked Sendable {
    private let lock = NSLock()
    private var indexes: [String: Int] = [:]

    func current(of key: String) -> Int {
        lock.withLock { indexes[key] ?? 0 }
    }

    func advance(_ key: String, to index: Int) {
        lock.withLock { indexes[key] = index }
    }
}

public struct FixedHostDataProvider: HostDataProvider {
    public enum Answer: Sendable, Equatable {
        case values([String: [Data]])
        case failure(HostCapabilityFailure)
        case never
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

    public let answer: Answer
    private let delivered = DeliveredSteps()

    public init(_ answer: Answer) {
        self.answer = answer
    }

    public init(entries: [String: Data]) {
        self.answer = .values(entries.mapValues { [$0] })
    }

    public init(strings: [String: String]) {
        self.answer = .values(strings.mapValues { [Data($0.utf8)] })
    }

    public init?(fixture: String) {
        switch fixture {
        case "denied": answer = .failure(.denied)
        case "unavailable": answer = .failure(.unavailable)
        case "pending": answer = .never
        default:
            guard let entries = try? JSONDecoder().decode([String: Entry].self, from: Data(fixture.utf8)),
                  entries.values.allSatisfy({ Self.changesWithEveryStep($0.values) }) else { return nil }
            answer = .values(entries.mapValues { $0.values.map { Data($0.utf8) } })
        }
    }

    private static func changesWithEveryStep(_ values: [String]) -> Bool {
        !values.isEmpty && zip(values, values.dropFirst()).allSatisfy { $0 != $1 }
    }

    public func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>? {
        switch answer {
        case .values(let entries):
            guard let steps = entries[key], let current = step(of: steps, at: delivered.current(of: key)) else { return .failure(.unavailable) }
            return .success(current)
        case .failure(let failure):
            return .failure(failure)
        case .never:
            return nil
        }
    }

    public func readData(forKey key: String) async throws -> Data {
        guard let answer = answerAvailableAtOnce(forKey: key) else { return try await waitForever() }
        return try answer.get()
    }

    public func nextData(forKey key: String, after last: Data?) async throws -> Data {
        let current = try await readData(forKey: key)
        guard current == last, case .values(let entries) = answer, let steps = entries[key] else { return current }
        let index = delivered.current(of: key) + 1
        guard let next = step(of: steps, at: index) else { return try await waitForever() }
        delivered.advance(key, to: index)
        return next
    }

    private func step(of steps: [Data], at index: Int) -> Data? {
        steps.indices.contains(index) ? steps[index] : nil
    }

    private func waitForever() async throws -> Data {
        try await Task.sleep(for: .seconds(86_400))
        throw HostCapabilityFailure.unavailable
    }
}

public enum HostAction: Sendable, Equatable {
    case prompt(String)
    case emit(name: String, payload: String)
    case copy(String)
}

public protocol HostProvider: Sendable {
    func perform(_ action: HostAction) async throws
    func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>?
    func respond(to call: HostCall) async throws -> Data
    func answerAvailableAtOnce(forCall call: HostCall) -> Result<Data, HostCapabilityFailure>?
    func approve(_ call: HostCall) async -> Bool
}

extension HostProvider {
    public func respond(to call: HostCall) async throws -> Data {
        throw HostCapabilityFailure.unavailable
    }

    public func answerAvailableAtOnce(forCall call: HostCall) -> Result<Data, HostCapabilityFailure>? {
        nil
    }

    public func approve(_ call: HostCall) async -> Bool {
        false
    }

    public func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>? {
        nil
    }
}

public struct HostLimits: Sendable, Equatable {
    public var maximumRequestsPerMinute = 30
    public var maximumConcurrentRequests = 4
    public var maximumPayloadBytes = 64 << 10
    public var maximumReplyBytes = 4 << 20
    public var maximumApprovalsPerMinute = 5
    public var timeout: Duration = .seconds(10)
    public var callTimeout: Duration = .seconds(60)

    public init() {}

    func timeout(for kind: HostActionKind) -> Duration {
        if case .call = kind { return callTimeout }
        return timeout
    }
}

extension Duration {
    var inSeconds: Double {
        max(Double(components.seconds) + Double(components.attoseconds) / 1e18, 0.001)
    }
}

extension HostActionKind {
    var payloadBytes: Int {
        switch self {
        case .prompt(let text), .copy(let text): text.utf8.count
        case .emit(let name, let payload): name.utf8.count + payload.utf8.count
        case .call(let name, let payload): name.utf8.count + payload.count
        }
    }
}

public struct HostAccess: Sendable {
    public let isGranted: Bool
    public let provider: (any HostProvider)?
    public var limits: HostLimits

    public static let none = HostAccess(isGranted: false, provider: nil)

    public init(isGranted: Bool, provider: (any HostProvider)?, limits: HostLimits = HostLimits()) {
        self.isGranted = isGranted
        self.provider = provider
        self.limits = limits
    }

    public static func granted(_ provider: any HostProvider, limits: HostLimits = HostLimits()) -> HostAccess {
        HostAccess(isGranted: true, provider: provider, limits: limits)
    }
}

public final class RecordingHostProvider: HostProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var storedActions: [HostAction] = []
    private var storedCalls: [HostCall] = []
    private var storedApprovals: [HostCall] = []
    private let handler: (@Sendable (HostAction) -> Result<Void, HostCapabilityFailure>)?
    private let replies: [String: Data]
    private let approves: Bool

    public init(
        replies: [String: String] = [:],
        approves: Bool = false,
        handler: (@Sendable (HostAction) -> Result<Void, HostCapabilityFailure>)? = nil
    ) {
        self.replies = replies.mapValues { Data($0.utf8) }
        self.approves = approves
        self.handler = handler
    }

    public var actions: [HostAction] {
        lock.withLock { storedActions }
    }

    public var calls: [HostCall] {
        lock.withLock { storedCalls }
    }

    public var approvalRequests: [HostCall] {
        lock.withLock { storedApprovals }
    }

    public func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>? {
        lock.withLock { storedActions.append(action) }
        return handler?(action) ?? .success(())
    }

    public func perform(_ action: HostAction) async throws {
        lock.withLock { storedActions.append(action) }
        if let result = handler?(action), case .failure(let error) = result {
            throw error
        }
    }

    public func respond(to call: HostCall) async throws -> Data {
        lock.withLock { storedCalls.append(call) }
        guard let reply = replies[call.name] else { throw HostCapabilityFailure.unavailable }
        return reply
    }

    public func approve(_ call: HostCall) async -> Bool {
        lock.withLock { storedApprovals.append(call) }
        return approves
    }
}

public struct FixedHostProvider: HostProvider {
    public enum Answer: Sendable, Equatable {
        case allow
        case replies([String: Data])
        case failure(HostCapabilityFailure)
        case never
    }

    public let answer: Answer

    public init(_ answer: Answer) {
        self.answer = answer
    }

    public init?(fixture: String) {
        switch fixture {
        case "denied": answer = .failure(.denied)
        case "unavailable": answer = .failure(.unavailable)
        case "pending": answer = .never
        case "allow": answer = .allow
        default:
            guard let replies = try? JSONDecoder().decode([String: String].self, from: Data(fixture.utf8)) else { return nil }
            answer = .replies(replies.mapValues { Data($0.utf8) })
        }
    }

    public func perform(_ action: HostAction) async throws {
        _ = try await replies()
    }

    public func respond(to call: HostCall) async throws -> Data {
        guard let reply = try await replies()[call.name] else { throw HostCapabilityFailure.unavailable }
        return reply
    }

    public func approve(_ call: HostCall) async -> Bool {
        true
    }

    private func replies() async throws -> [String: Data] {
        switch answer {
        case .allow: return [:]
        case .replies(let replies): return replies
        case .failure(let failure): throw failure
        case .never:
            try await Task.sleep(for: .seconds(86_400))
            throw HostCapabilityFailure.unavailable
        }
    }
}
