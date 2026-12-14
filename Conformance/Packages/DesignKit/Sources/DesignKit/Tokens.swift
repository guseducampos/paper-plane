import SwiftUI

public enum DKSpacing {
    public static let small: Double = 8
    public static let medium: Double = 16
    static let internalOnly: Double = 99
}

public enum DKTone: CaseIterable {
    case calm
    case alert

    public var label: String {
        switch self {
        case .calm: "Calm"
        case .alert: "Alert"
        }
    }
}

public struct DKPrice: Equatable {
    public let cents: Int
    let currency: String

    public init(cents: Int) {
        self.cents = cents
        self.currency = "USD"
    }

    public var formatted: String {
        "\(currency) \(cents / 100).\(String(format: "%02d", cents % 100))"
    }

    public func adding(_ other: DKPrice) -> DKPrice {
        DKPrice(cents: cents + other.cents)
    }

    func internalTotal() -> Int {
        cents
    }
}

public let dkVersion = "1.2.0"
let dkInternalBuild = 42

public func dkGreeting(for name: String) -> String {
    "\(dkPrefix()) \(name)"
}

func dkPrefix() -> String {
    "Hello,"
}

extension Color {
    public static let dkAccent = Color(red: 0.8, green: 0.2, blue: 0.4)
    static let dkInternalShade = Color(white: 0.3)
}

public protocol DKThemed {
    var themeName: String { get }
}

public struct DKInset {
    public var top: Double
    public var bottom: Double
}

public struct DKTheme: DKThemed {
    public let themeName: String

    public init(themeName: String) {
        self.themeName = themeName
    }
}

public func dkDescribe(_ themed: DKTheme) -> String {
    "theme \(themed.themeName)"
}

extension DKPrice {
    func tagged<Value: Equatable>(_ value: Value) -> String {
        "\(value) \(cents)"
    }
}

public func dkLabel(_ value: Int) -> String {
    "int \(value)"
}

func dkLabel(_ value: String) -> String {
    "string \(value)"
}

func dkCaption(_ value: Int) -> String {
    "internal \(value)"
}

public func dkCaption(_ value: String) -> String {
    "public \(value)"
}
