import Foundation

public enum Capability: String, Sendable, Equatable {
    case location
}

public enum CapabilityRefusalReason: Sendable, Equatable {
    case notGranted
    case noProvider
    case tooManyRequests
    case tooManyInFlight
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

    public static let none = CapabilityAccess()

    public init(location: LocationAccess = .none) {
        self.location = location
    }
}

public let maximumRecordedCapabilityRefusals = 100

struct CapabilityLedger {
    private(set) var refusals: [CapabilityRefusal] = []
    private(set) var refusedCount = 0
    private var admittedLocations: [ContinuousClock.Instant] = []

    mutating func admitLocation(_ access: LocationAccess, inFlight: Int, at now: ContinuousClock.Instant = .now) -> CapabilityRefusal? {
        guard access.isGranted else { return refuse(.location, .notGranted) }
        guard access.provider != nil else { return refuse(.location, .noProvider) }
        guard inFlight < access.limits.maximumConcurrentRequests else { return refuse(.location, .tooManyInFlight) }
        admittedLocations.removeAll { now - $0 > .seconds(60) }
        guard admittedLocations.count < access.limits.maximumRequestsPerMinute else { return refuse(.location, .tooManyRequests) }
        admittedLocations.append(now)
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
