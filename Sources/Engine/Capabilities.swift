import Foundation

public enum Capability: String, Sendable, Equatable {
    case location
    case hostData
    case host
}

public enum CapabilityRefusalReason: Sendable, Equatable {
    case notGranted
    case noProvider
    case tooManyRequests
    case tooManyInFlight
    case providerTimedOut
    case payloadTooLarge
}

public struct CapabilityRefusal: Sendable, Equatable {
    public let capability: Capability
    public let reason: CapabilityRefusalReason

    public init(capability: Capability, reason: CapabilityRefusalReason) {
        self.capability = capability
        self.reason = reason
    }
}

public struct CapabilityAccess: Sendable {
    public var location: LocationAccess
    public var hostData: HostDataAccess
    public var host: HostAccess

    public static let none = CapabilityAccess()

    public init(
        location: LocationAccess = .none,
        hostData: HostDataAccess = .none,
        host: HostAccess = .none
    ) {
        self.location = location
        self.hostData = hostData
        self.host = host
    }
}

public let maximumRecordedCapabilityRefusals = 100

struct CapabilityLedger {
    private(set) var refusals: [CapabilityRefusal] = []
    private(set) var refusedCount = 0
    private var admittedLocations: [ContinuousClock.Instant] = []
    private var admittedHostData: [ContinuousClock.Instant] = []
    private var admittedHostActions: [ContinuousClock.Instant] = []
    var locationProviderTimedOut = false
    var hostDataProviderTimedOut = false
    var hostProviderTimedOut = false

    mutating func admitLocation(_ access: LocationAccess, inFlight: Int, at now: ContinuousClock.Instant = .now) -> CapabilityRefusal? {
        guard access.isGranted else { return refuse(.location, .notGranted) }
        guard access.provider != nil else { return refuse(.location, .noProvider) }
        guard !locationProviderTimedOut else { return refuse(.location, .providerTimedOut) }
        guard inFlight < access.limits.maximumConcurrentRequests else { return refuse(.location, .tooManyInFlight) }
        admittedLocations.removeAll { now - $0 > .seconds(60) }
        guard admittedLocations.count < access.limits.maximumRequestsPerMinute else { return refuse(.location, .tooManyRequests) }
        admittedLocations.append(now)
        return nil
    }

    mutating func admitHostData(_ access: HostDataAccess, inFlight: Int, at now: ContinuousClock.Instant = .now) -> CapabilityRefusal? {
        guard access.isGranted else { return refuse(.hostData, .notGranted) }
        guard access.provider != nil else { return refuse(.hostData, .noProvider) }
        guard !hostDataProviderTimedOut else { return refuse(.hostData, .providerTimedOut) }
        guard inFlight < access.limits.maximumConcurrentRequests else { return refuse(.hostData, .tooManyInFlight) }
        admittedHostData.removeAll { now - $0 > .seconds(60) }
        guard admittedHostData.count < access.limits.maximumRequestsPerMinute else { return refuse(.hostData, .tooManyRequests) }
        admittedHostData.append(now)
        return nil
    }

    mutating func admitHostAction(_ access: HostAccess, payloadBytes: Int, inFlight: Int, at now: ContinuousClock.Instant = .now) -> CapabilityRefusal? {
        guard access.isGranted else { return refuse(.host, .notGranted) }
        guard access.provider != nil else { return refuse(.host, .noProvider) }
        guard !hostProviderTimedOut else { return refuse(.host, .providerTimedOut) }
        guard payloadBytes <= access.limits.maximumPayloadBytes else { return refuse(.host, .payloadTooLarge) }
        guard inFlight < access.limits.maximumConcurrentRequests else { return refuse(.host, .tooManyInFlight) }
        admittedHostActions.removeAll { now - $0 > .seconds(60) }
        guard admittedHostActions.count < access.limits.maximumRequestsPerMinute else { return refuse(.host, .tooManyRequests) }
        admittedHostActions.append(now)
        return nil
    }

    private mutating func refuse(_ capability: Capability, _ reason: CapabilityRefusalReason) -> CapabilityRefusal {
        let refusal = CapabilityRefusal(capability: capability, reason: reason)
        refusedCount += 1
        if refusals.count < maximumRecordedCapabilityRefusals {
            refusals.append(refusal)
        }
        return refusal
    }
}
