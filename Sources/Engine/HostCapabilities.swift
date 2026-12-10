import EngineVM
import Foundation

public enum HostCapabilityFailure: Error, Sendable, Equatable {
    case denied
    case unavailable
}

public protocol HostDataProvider: Sendable {
    func readData(forKey key: String) async throws -> Data
    func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>?
}

extension HostDataProvider {
    public func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>? {
        nil
    }
}

public struct HostDataLimits: Sendable, Equatable {
    public var maximumRequestsPerMinute = 60
    public var maximumConcurrentRequests = 8
    public var maximumBytes = 4 << 20
    public var timeout: Duration = .seconds(10)

    public init() {}

    var timeoutSeconds: Double {
        max(Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18, 0.001)
    }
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

public struct FixedHostDataProvider: HostDataProvider {
    public enum Answer: Sendable, Equatable {
        case values([String: Data])
        case failure(HostCapabilityFailure)
        case never
    }

    public let answer: Answer

    public init(_ answer: Answer) {
        self.answer = answer
    }

    public init(entries: [String: Data]) {
        self.answer = .values(entries)
    }

    public init(strings: [String: String]) {
        self.answer = .values(strings.mapValues { Data($0.utf8) })
    }

    public init?(fixture: String) {
        switch fixture {
        case "denied": answer = .failure(.denied)
        case "unavailable": answer = .failure(.unavailable)
        case "pending": answer = .never
        default:
            guard let raw = fixture.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([String: String].self, from: raw) else {
                return nil
            }
            answer = .values(decoded.mapValues { Data($0.utf8) })
        }
    }

    public func answerAvailableAtOnce(forKey key: String) -> Result<Data, HostCapabilityFailure>? {
        switch answer {
        case .values(let map):
            if let data = map[key] { return .success(data) }
            return .failure(.unavailable)
        case .failure(let failure):
            return .failure(failure)
        case .never:
            return nil
        }
    }

    public func readData(forKey key: String) async throws -> Data {
        switch answer {
        case .values(let map):
            guard let data = map[key] else { throw HostCapabilityFailure.unavailable }
            return data
        case .failure(let failure):
            throw failure
        case .never:
            try await Task.sleep(for: .seconds(86_400))
            throw HostCapabilityFailure.unavailable
        }
    }
}

public enum HostAction: Sendable, Equatable {
    case prompt(String)
    case emit(name: String, payload: String)
    case copy(String)

    init(_ kind: HostActionKind) {
        switch kind {
        case .prompt(let text): self = .prompt(text)
        case .emit(let name, let payload): self = .emit(name: name, payload: payload)
        case .copy(let text): self = .copy(text)
        }
    }

    var payloadBytes: Int {
        switch self {
        case .prompt(let text): text.utf8.count
        case .emit(let name, let payload): name.utf8.count + payload.utf8.count
        case .copy(let text): text.utf8.count
        }
    }
}

public protocol HostProvider: Sendable {
    func perform(_ action: HostAction) async throws
    func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>?
}

extension HostProvider {
    public func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>? {
        nil
    }
}

public struct HostLimits: Sendable, Equatable {
    public var maximumRequestsPerMinute = 30
    public var maximumConcurrentRequests = 4
    public var maximumPayloadBytes = 64 << 10
    public var timeout: Duration = .seconds(10)

    public init() {}

    var timeoutSeconds: Double {
        max(Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18, 0.001)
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
    private let handler: (@Sendable (HostAction) -> Result<Void, HostCapabilityFailure>)?

    public init(handler: (@Sendable (HostAction) -> Result<Void, HostCapabilityFailure>)? = nil) {
        self.handler = handler
    }

    public var actions: [HostAction] {
        lock.withLock { storedActions }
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
}

private func hostDataResult(of answer: Result<Data, HostCapabilityFailure>, asText: Bool, maximumBytes: Int) -> HostDataResult {
    switch answer {
    case .success(let data):
        guard data.count <= maximumBytes else { return .failure(.unavailable) }
        if asText {
            guard let text = String(data: data, encoding: .utf8) else { return .failure(.unavailable) }
            return .text(text)
        }
        return .data(data)
    case .failure(.denied):
        return .failure(.denied)
    case .failure(.unavailable):
        return .failure(.unavailable)
    }
}

private func refusedHostData(_ refusal: CapabilityRefusal) -> HostDataResult {
    switch refusal.reason {
    case .notGranted, .noProvider: .failure(.denied)
    case .tooManyRequests, .tooManyInFlight, .providerTimedOut, .payloadTooLarge: .failure(.unavailable)
    }
}

private func hostActionResult(of answer: Result<Void, HostCapabilityFailure>) -> HostActionResult {
    switch answer {
    case .success: .ok
    case .failure(.denied): .failure(.denied)
    case .failure(.unavailable): .failure(.unavailable)
    }
}

private func refusedHostAction(_ refusal: CapabilityRefusal) -> HostActionResult {
    switch refusal.reason {
    case .notGranted, .noProvider: .failure(.denied)
    case .tooManyRequests, .tooManyInFlight, .providerTimedOut, .payloadTooLarge: .failure(.unavailable)
    }
}

private func askHostDataProvider(_ provider: any HostDataProvider, key: String, asText: Bool, maximumBytes: Int) async -> HostDataResult {
    do {
        let data = try await provider.readData(forKey: key)
        return hostDataResult(of: .success(data), asText: asText, maximumBytes: maximumBytes)
    } catch let failure as HostCapabilityFailure {
        return hostDataResult(of: .failure(failure), asText: asText, maximumBytes: maximumBytes)
    } catch {
        return .failure(.unavailable)
    }
}

private func askHostProvider(_ provider: any HostProvider, action: HostAction) async -> HostActionResult {
    do {
        try await provider.perform(action)
        return .ok
    } catch let failure as HostCapabilityFailure {
        return hostActionResult(of: .failure(failure))
    } catch {
        return .failure(.unavailable)
    }
}

private final class HostDataResultBox: @unchecked Sendable {
    var result: HostDataResult = .failure(.unavailable)
}

private final class HostActionResultBox: @unchecked Sendable {
    var result: HostActionResult = .failure(.unavailable)
}

func answerHostDataAndWait(_ request: HostDataRequestRecord, access: HostDataAccess, ledger: inout CapabilityLedger) -> HostDataResult {
    if let refusal = ledger.admitHostData(access, inFlight: 0) {
        return refusedHostData(refusal)
    }
    guard let provider = access.provider else { return .failure(.unavailable) }
    if let immediate = provider.answerAvailableAtOnce(forKey: request.key) {
        return hostDataResult(of: immediate, asText: request.asText, maximumBytes: access.limits.maximumBytes)
    }
    let done = DispatchSemaphore(value: 0)
    let box = HostDataResultBox()
    let maxBytes = access.limits.maximumBytes
    let task = Task.detached {
        box.result = await askHostDataProvider(provider, key: request.key, asText: request.asText, maximumBytes: maxBytes)
        done.signal()
    }
    if done.wait(timeout: .now() + access.limits.timeoutSeconds) == .timedOut {
        task.cancel()
        ledger.hostDataProviderTimedOut = true
        return .failure(.unavailable)
    }
    return box.result
}

func answerHostActionAndWait(_ request: HostActionRequestRecord, access: HostAccess, ledger: inout CapabilityLedger) -> HostActionResult {
    let action = HostAction(request.kind)
    if let refusal = ledger.admitHostAction(access, payloadBytes: action.payloadBytes, inFlight: 0) {
        return refusedHostAction(refusal)
    }
    guard let provider = access.provider else { return .failure(.unavailable) }
    if let immediate = provider.answerAvailableAtOnce(for: action) {
        return hostActionResult(of: immediate)
    }
    let done = DispatchSemaphore(value: 0)
    let box = HostActionResultBox()
    let task = Task.detached {
        box.result = await askHostProvider(provider, action: action)
        done.signal()
    }
    if done.wait(timeout: .now() + access.limits.timeoutSeconds) == .timedOut {
        task.cancel()
        ledger.hostProviderTimedOut = true
        return .failure(.unavailable)
    }
    return box.result
}

struct HostDataFlight {
    let id: Int
    let asked: Task<Void, Never>
    let timeout: ScheduledWake
}

struct HostActionFlight {
    let id: Int
    let asked: Task<Void, Never>
    let timeout: ScheduledWake
}

extension ProgramSession {
    @MainActor
    func beginHostDataRequest(_ request: HostDataRequestRecord, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        let access = capabilityAccess.hostData
        if let refusal = capabilityLedger.admitHostData(access, inFlight: hostDataFlights.count) {
            capabilityRefused?(refusal)
            machine.answerHostDataRequestAtOnce(request.id, with: refusedHostData(refusal))
            wakeAtOnce(task)
            return
        }
        guard let provider = access.provider else { return }
        let maxBytes = access.limits.maximumBytes
        if let answer = provider.answerAvailableAtOnce(forKey: request.key) {
            machine.answerHostDataRequestAtOnce(request.id, with: hostDataResult(of: answer, asText: request.asText, maximumBytes: maxBytes))
            wakeAtOnce(task)
            return
        }
        let relay = HostCapabilityRelay(self)
        let asked = Task.detached {
            let result = await askHostDataProvider(provider, key: request.key, asText: request.asText, maximumBytes: maxBytes)
            await MainActor.run {
                relay.session?.hostDataFinished(task: task, id: request.id, result: result)
            }
        }
        let timeout = clock.schedule(after: access.limits.timeout) { [weak self] in
            self?.hostDataFinished(task: task, id: request.id, result: .failure(.unavailable))
        }
        hostDataFlights[task] = HostDataFlight(id: request.id, asked: asked, timeout: timeout)
    }

    @MainActor
    func hostDataFinished(task: Int, id: Int, result: HostDataResult) {
        guard !isSessionClosed, let flight = hostDataFlights[task], flight.id == id else { return }
        hostDataFlights[task] = nil
        flight.timeout.cancel()
        flight.asked.cancel()
        machine.completeHostDataRequest(id, with: result)
        deliverResume(task)
    }

    func cancelHostDataRequest(of task: Int) {
        guard let flight = hostDataFlights.removeValue(forKey: task) else { return }
        flight.asked.cancel()
        flight.timeout.cancel()
        machine.discardHostDataRequest(flight.id)
    }

    func cancelAllHostDataRequests() {
        for flight in hostDataFlights.values {
            flight.asked.cancel()
            flight.timeout.cancel()
        }
        hostDataFlights = [:]
    }

    @MainActor
    func beginHostActionRequest(_ request: HostActionRequestRecord, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        let access = capabilityAccess.host
        let action = HostAction(request.kind)
        if let refusal = capabilityLedger.admitHostAction(access, payloadBytes: action.payloadBytes, inFlight: hostActionFlights.count) {
            capabilityRefused?(refusal)
            machine.answerHostActionRequestAtOnce(request.id, with: refusedHostAction(refusal))
            wakeAtOnce(task)
            return
        }
        guard let provider = access.provider else { return }
        if let answer = provider.answerAvailableAtOnce(for: action) {
            machine.answerHostActionRequestAtOnce(request.id, with: hostActionResult(of: answer))
            wakeAtOnce(task)
            return
        }
        let relay = HostCapabilityRelay(self)
        let asked = Task.detached {
            let result = await askHostProvider(provider, action: action)
            await MainActor.run {
                relay.session?.hostActionFinished(task: task, id: request.id, result: result)
            }
        }
        let timeout = clock.schedule(after: access.limits.timeout) { [weak self] in
            self?.hostActionFinished(task: task, id: request.id, result: .failure(.unavailable))
        }
        hostActionFlights[task] = HostActionFlight(id: request.id, asked: asked, timeout: timeout)
    }

    @MainActor
    func hostActionFinished(task: Int, id: Int, result: HostActionResult) {
        guard !isSessionClosed, let flight = hostActionFlights[task], flight.id == id else { return }
        hostActionFlights[task] = nil
        flight.timeout.cancel()
        flight.asked.cancel()
        machine.completeHostActionRequest(id, with: result)
        deliverResume(task)
    }

    func cancelHostActionRequest(of task: Int) {
        guard let flight = hostActionFlights.removeValue(forKey: task) else { return }
        flight.asked.cancel()
        flight.timeout.cancel()
        machine.discardHostActionRequest(flight.id)
    }

    func cancelAllHostActionRequests() {
        for flight in hostActionFlights.values {
            flight.asked.cancel()
            flight.timeout.cancel()
        }
        hostActionFlights = [:]
    }
}

private final class HostCapabilityRelay: @unchecked Sendable {
    weak var session: ProgramSession?

    init(_ session: ProgramSession) {
        self.session = session
    }
}
