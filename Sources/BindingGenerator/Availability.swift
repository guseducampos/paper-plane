public enum PlatformVersion: Sendable, Hashable {
    case unavailable
    case always
    case since(APIVersion)

    init(introduced: APIVersion?) {
        self = introduced.map(PlatformVersion.since) ?? .always
    }

    var isAvailable: Bool {
        self != .unavailable
    }

    var newerVersion: APIVersion? {
        guard case .since(let version) = self else { return nil }
        return version
    }

    func isCovered(by outer: PlatformVersion) -> Bool {
        switch (self, outer) {
        case (_, .unavailable): true
        case (.unavailable, _): false
        case (.always, _): true
        case (.since, .always): false
        case (.since(let inner), .since(let outerVersion)): inner <= outerVersion
        }
    }

    static func newest(_ first: PlatformVersion, _ second: PlatformVersion) -> PlatformVersion {
        switch (first, second) {
        case (.unavailable, _), (_, .unavailable): .unavailable
        case (.always, let other), (let other, .always): other
        case (.since(let a), .since(let b)): .since(max(a, b))
        }
    }
}

public struct Availability: Sendable, Hashable {
    public var macOS: PlatformVersion
    public var iOS: PlatformVersion

    public init(macOS: PlatformVersion, iOS: PlatformVersion) {
        self.macOS = macOS
        self.iOS = iOS
    }

    public init(onBoth introduced: APIVersion?) {
        self.init(macOS: PlatformVersion(introduced: introduced), iOS: PlatformVersion(introduced: introduced))
    }

    public static let everywhere = Availability(macOS: .always, iOS: .always)

    public subscript(platform: InterfacePlatform) -> PlatformVersion {
        get {
            switch platform {
            case .macOS: macOS
            case .iOS: iOS
            }
        }
        set {
            switch platform {
            case .macOS: macOS = newValue
            case .iOS: iOS = newValue
            }
        }
    }

    var availablePlatforms: [InterfacePlatform] {
        InterfacePlatform.allCases.filter { self[$0].isAvailable }
    }

    func isCovered(by outer: Availability) -> Bool {
        InterfacePlatform.allCases.allSatisfy { self[$0].isCovered(by: outer[$0]) }
    }

    func narrowed(to outer: Availability) -> Availability {
        var result = self
        for platform in InterfacePlatform.allCases where !outer[platform].isAvailable {
            result[platform] = .unavailable
        }
        return result
    }

    static func newest(_ first: Availability, _ second: Availability) -> Availability {
        Availability(macOS: .newest(first.macOS, second.macOS), iOS: .newest(first.iOS, second.iOS))
    }
}

extension APIEntry {
    public var availability: Availability {
        platforms ?? Availability(onBoth: introduced)
    }
}
