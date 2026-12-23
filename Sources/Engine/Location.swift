import EngineVM
import Foundation

public struct LocationFix: Sendable, Equatable {
    public let latitude: Double
    public let longitude: Double
    public let horizontalAccuracy: Double
    public let timestamp: Date

    public init(latitude: Double, longitude: Double, horizontalAccuracy: Double, timestamp: Date) {
        self.latitude = latitude
        self.longitude = longitude
        self.horizontalAccuracy = horizontalAccuracy
        self.timestamp = timestamp
    }
}

public enum LocationFailure: Error, Sendable, Equatable {
    case denied
    case unavailable
}

public protocol LocationProvider: Sendable {
    func currentLocation() async throws -> LocationFix
    func answerAvailableAtOnce() -> Result<LocationFix, LocationFailure>?
}

extension LocationProvider {
    public func answerAvailableAtOnce() -> Result<LocationFix, LocationFailure>? {
        nil
    }
}

public struct LocationLimits: Sendable, Equatable {
    public var maximumRequestsPerMinute = 10
    public var maximumConcurrentRequests = 4
    public var timeout: Duration = .seconds(30)

    public init() {}

    var timeoutSeconds: Double {
        max(Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18, 0.001)
    }
}

public struct LocationAccess: Sendable {
    public let isGranted: Bool
    public let provider: (any LocationProvider)?
    public var limits: LocationLimits

    public static let none = LocationAccess(isGranted: false, provider: nil)

    public init(isGranted: Bool, provider: (any LocationProvider)?, limits: LocationLimits = LocationLimits()) {
        self.isGranted = isGranted
        self.provider = provider
        self.limits = limits
    }

    public static func granted(_ provider: any LocationProvider, limits: LocationLimits = LocationLimits()) -> LocationAccess {
        LocationAccess(isGranted: true, provider: provider, limits: limits)
    }
}

public struct FixedLocationProvider: LocationProvider {
    public enum Answer: Sendable, Equatable {
        case fix(LocationFix)
        case fixAtAnswerTime(latitude: Double, longitude: Double, horizontalAccuracy: Double)
        case failure(LocationFailure)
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
        default:
            guard let values = plausibleNumbers(fixture, count: 4) else { return nil }
            answer = .fix(LocationFix(latitude: values[0], longitude: values[1], horizontalAccuracy: values[2], timestamp: Date(timeIntervalSince1970: values[3])))
        }
    }

    public init?(demoCoordinate text: String) {
        if let fixed = FixedLocationProvider(fixture: text) {
            self = fixed
            return
        }
        guard let values = plausibleNumbers(text, count: 2) ?? plausibleNumbers(text, count: 3) else { return nil }
        answer = .fixAtAnswerTime(latitude: values[0], longitude: values[1], horizontalAccuracy: values.count > 2 ? values[2] : 0)
    }

    public func answerAvailableAtOnce() -> Result<LocationFix, LocationFailure>? {
        switch answer {
        case .fix(let fix): .success(fix)
        case .failure(let failure): .failure(failure)
        case .fixAtAnswerTime, .never: nil
        }
    }

    public func currentLocation() async throws -> LocationFix {
        switch answer {
        case .fix(let fix):
            return fix
        case .fixAtAnswerTime(let latitude, let longitude, let accuracy):
            return LocationFix(latitude: latitude, longitude: longitude, horizontalAccuracy: accuracy, timestamp: Date())
        case .failure(let failure):
            throw failure
        case .never:
            try await Task.sleep(for: .seconds(86_400))
            throw LocationFailure.unavailable
        }
    }
}

public struct CoarseLocationProvider: LocationProvider {
    public let base: any LocationProvider
    public let gridDegrees: Double
    public let minimumAccuracy: Double

    public init(wrapping base: any LocationProvider, gridDegrees: Double = 0.01, minimumAccuracy: Double = 1_000) {
        self.base = base
        self.gridDegrees = gridDegrees
        self.minimumAccuracy = minimumAccuracy
    }

    public func currentLocation() async throws -> LocationFix {
        let fix = try await base.currentLocation()
        guard gridDegrees.isFinite, gridDegrees > 0 else { return fix }
        return LocationFix(
            latitude: (fix.latitude / gridDegrees).rounded() * gridDegrees,
            longitude: (fix.longitude / gridDegrees).rounded() * gridDegrees,
            horizontalAccuracy: max(fix.horizontalAccuracy, minimumAccuracy),
            timestamp: fix.timestamp
        )
    }
}

private let largestFixSeconds = 1e11

private func plausibleNumbers(_ text: String, count: Int) -> [Double]? {
    let fields = text.split(separator: ",", omittingEmptySubsequences: false).map { Double($0.trimmingCharacters(in: .whitespaces)) }
    guard fields.count == count, fields.allSatisfy({ $0 != nil }) else { return nil }
    let values = fields.compactMap { $0 }
    let fix = LocationFix(
        latitude: values[0], longitude: values[1], horizontalAccuracy: count > 2 ? values[2] : 0,
        timestamp: Date(timeIntervalSince1970: count > 3 ? values[3] : 0)
    )
    guard case .fix = locationResult(of: fix) else { return nil }
    return values
}

func locationResult(of fix: LocationFix) -> LocationResult {
    let seconds = fix.timestamp.timeIntervalSince1970
    guard fix.latitude.isFinite, abs(fix.latitude) <= 90, fix.longitude.isFinite, abs(fix.longitude) <= 180,
          fix.horizontalAccuracy.isFinite, fix.horizontalAccuracy >= 0, seconds.isFinite, abs(seconds) <= largestFixSeconds else {
        return .failure(.unavailable)
    }
    return .fix(
        latitude: fix.latitude, longitude: fix.longitude, horizontalAccuracy: fix.horizontalAccuracy,
        secondsSinceReferenceDate: fix.timestamp.timeIntervalSinceReferenceDate
    )
}

func locationResult(of answer: Result<LocationFix, LocationFailure>) -> LocationResult {
    switch answer {
    case .success(let fix): locationResult(of: fix)
    case .failure(.denied): .failure(.denied)
    case .failure(.unavailable): .failure(.unavailable)
    }
}

func askProvider(_ provider: any LocationProvider) async -> LocationResult {
    do {
        return locationResult(of: try await provider.currentLocation())
    } catch LocationFailure.denied {
        return .failure(.denied)
    } catch {
        return .failure(.unavailable)
    }
}

func refusedLocation(_ refusal: CapabilityRefusal) -> LocationResult {
    switch refusal.reason {
    case .notGranted, .noProvider: .failure(.denied)
    case .tooManyRequests, .tooManyInFlight, .providerTimedOut, .payloadTooLarge, .replyTooLarge, .undeclared, .contractViolation, .declined: .failure(.unavailable)
    }
}

private final class LocationAnswerBox: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: LocationResult = .failure(.unavailable)

    var result: LocationResult {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

final class ProviderExecutor: TaskExecutor, @unchecked Sendable {
    private let queue = DispatchQueue(label: "paper-plane.location-provider")

    func enqueue(_ job: consuming ExecutorJob) {
        let unowned = UnownedJob(job)
        let executor = asUnownedTaskExecutor()
        queue.async {
            unowned.runSynchronously(on: executor)
        }
    }
}

func answerAndWait(_ access: LocationAccess, ledger: inout CapabilityLedger) -> LocationResult {
    if let refusal = ledger.admitLocation(access, inFlight: 0) {
        return refusedLocation(refusal)
    }
    guard let provider = access.provider else { return .failure(.denied) }
    let box = LocationAnswerBox()
    let done = DispatchSemaphore(value: 0)
    let asked = Task(executorPreference: ProviderExecutor()) {
        box.result = await askProvider(provider)
        done.signal()
    }
    if done.wait(timeout: .now() + access.limits.timeoutSeconds) == .timedOut {
        asked.cancel()
        ledger.locationProviderTimedOut = true
        return .failure(.unavailable)
    }
    return box.result
}

struct LocationFlight {
    let id: Int
    let asked: Task<Void, Never>
    let timeout: ScheduledWake
}

extension ProgramSession {
    @MainActor
    func beginLocationRequest(_ id: Int, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        let access = capabilityAccess.location
        if let refusal = capabilityLedger.admitLocation(access, inFlight: locationFlights.count) {
            capabilityRefused?(refusal)
            machine.answerLocationRequestAtOnce(id, with: refusedLocation(refusal))
            wakeAtOnce(task)
            return
        }
        guard let provider = access.provider else { return }
        if let answer = provider.answerAvailableAtOnce() {
            machine.answerLocationRequestAtOnce(id, with: locationResult(of: answer))
            wakeAtOnce(task)
            return
        }
        let relay = LocationRelay(self)
        let asked = Task.detached {
            let result = await askProvider(provider)
            await MainActor.run {
                relay.session?.locationFinished(task: task, id: id, result: result)
            }
        }
        let timeout = clock.schedule(after: access.limits.timeout) { [weak self] in
            self?.locationFinished(task: task, id: id, result: .failure(.unavailable))
        }
        locationFlights[task] = LocationFlight(id: id, asked: asked, timeout: timeout)
    }

    @MainActor
    func locationFinished(task: Int, id: Int, result: LocationResult) {
        guard !isSessionClosed, let flight = locationFlights[task], flight.id == id else { return }
        locationFlights[task] = nil
        flight.timeout.cancel()
        flight.asked.cancel()
        machine.completeLocationRequest(id, with: result)
        deliverResume(task)
    }

    func cancelLocationRequest(of task: Int) {
        guard let flight = locationFlights.removeValue(forKey: task) else { return }
        flight.asked.cancel()
        flight.timeout.cancel()
        machine.discardLocationRequest(flight.id)
    }

    func cancelAllLocationRequests() {
        for flight in locationFlights.values {
            flight.asked.cancel()
            flight.timeout.cancel()
        }
        locationFlights = [:]
    }
}

private final class LocationRelay: @unchecked Sendable {
    weak var session: ProgramSession?

    init(_ session: ProgramSession) {
        self.session = session
    }
}
