import Foundation

public struct HostFixture: Codable, Sendable, Equatable {
    public var data: String?
    public var host: String?

    public init(data: String? = nil, host: String? = nil) {
        self.data = data
        self.host = host
    }

    public init?(json: String) {
        guard let decoded = try? JSONDecoder().decode(HostFixture.self, from: Data(json.utf8)) else { return nil }
        self = decoded
    }

    public func access() -> CapabilityAccess? {
        var access = CapabilityAccess()
        if let data {
            guard let provider = FixedHostDataProvider(fixture: data) else { return nil }
            access.hostData = .granted(provider)
        }
        if let host {
            guard let provider = FixedHostProvider(fixture: host) else { return nil }
            var limits = HostLimits()
            limits.maximumApprovalsPerMinute = limits.maximumRequestsPerMinute
            access.host = .granted(provider, limits: limits)
        }
        return access
    }
}
