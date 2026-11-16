import Foundation

enum ViewParameterKind {
    case string
    case localizedKey
    case localizedResource
    case double
    case cgFloat
    case int
    case bool
    case viewBuilder
    case value
    case action
    case boolBinding
    case stringBinding
    case intBinding
    case doubleBinding
    case intRange
    case doubleRange
    case styleValue
    case chartBuilder
    case plottable
    case shape
    case insettableShape
    case viewValue
    case valueArray
    case axis
    case unsupportedConcrete
    case unsupportedGeneric
    case unsupportedRange
    case unsupportedBuilder
}

struct ViewAPIParameter {
    let label: String?
    let kind: ViewParameterKind
    let hasDefault: Bool
    let valueType: String?
    let group: String?
}

struct OrderedNumberParameters {
    let lower: String
    let upper: String
    let lowerDefault: Double?
}

struct ViewAPI {
    let id: Int
    let owner: String
    let name: String
    let module: String
    let isCallable: Bool
    let isText: Bool
    let isChartContent: Bool
    let isDisfavored: Bool
    let parameters: [ViewAPIParameter]
    var valueType: String? = nil
    var hasReceiver = false
    var isValueOnly = false
    var isStaticMember = false
    var isProperty = false
    var introduced: SystemVersion? = nil
    var isImage = false
}

let swiftUIAPIsByName = Dictionary(grouping: swiftUIEntries) { "\($0.owner).\($0.name)" }
let swiftUIViewNames = Set(swiftUIEntries.filter { $0.module != chartsModule && !$0.isValueOnly }.map(\.owner)).subtracting(["View"])
let chartsTypeNames = Set(swiftUIEntries.filter { $0.module == chartsModule && !$0.isValueOnly }.map(\.owner)).subtracting(["View", "ChartContent"])
let chartsModule = "Charts"

public struct SystemVersion: Sendable, Hashable, Comparable {
    public let major: Int
    public let minor: Int

    public init(_ major: Int, _ minor: Int) {
        self.major = major
        self.minor = minor
    }

    public static func < (first: SystemVersion, second: SystemVersion) -> Bool {
        (first.major, first.minor) < (second.major, second.minor)
    }

    public static var current: SystemVersion {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return SystemVersion(version.majorVersion, version.minorVersion)
    }
}
