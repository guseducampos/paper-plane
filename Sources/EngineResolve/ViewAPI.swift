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
    var acceptsDates = false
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
    var availability: APIAvailability = .everywhere
    var isImage = false
}

public enum TargetPlatform: String, Sendable, CaseIterable {
    case macOS
    case iOS

    public static var current: TargetPlatform {
        #if os(iOS)
        .iOS
        #else
        .macOS
        #endif
    }

    public init?(argument: String) {
        switch argument.lowercased() {
        case "macos": self = .macOS
        case "ios": self = .iOS
        default: return nil
        }
    }
}

struct APIAvailability: Sendable {
    let macOS: SystemVersion?
    let iOS: SystemVersion?

    static let everywhere = APIAvailability(macOS: SystemVersion(26, 0), iOS: SystemVersion(26, 0))

    func version(on platform: TargetPlatform) -> SystemVersion? {
        switch platform {
        case .macOS: macOS
        case .iOS: iOS
        }
    }

    var isOnlyOnIOS: Bool {
        macOS == nil
    }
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

    public static func newestInBindings(on platform: TargetPlatform) -> SystemVersion {
        let entryVersions = swiftUIEntries.compactMap { $0.availability.version(on: platform) }
        let valueVersions = swiftUIValueAvailability.values.flatMap(\.values).compactMap { $0.version(on: platform) }
        return (entryVersions + valueVersions).max() ?? APIAvailability.everywhere.macOS ?? SystemVersion(26, 0)
    }
}

let platformAlternatives: [String: String] = [
    "View.interactiveDismissDisabled": "leave it out; on macOS the engine draws sheets inside the program's bounds",
    "View.presentationCornerRadius": "leave it out; on macOS the engine draws sheets inside the program's bounds",
    "View.presentationDetents": "leave it out; on macOS the engine draws sheets inside the program's bounds",
    "PresentationDetent.medium": "leave presentationDetents out; on macOS the engine draws sheets inside the program's bounds",
    "PresentationDetent.large": "leave presentationDetents out; on macOS the engine draws sheets inside the program's bounds",
    "View.presentationDragIndicator": "leave it out; on macOS the engine draws sheets inside the program's bounds",
    "View.navigationBarBackButtonHidden": "leave it out; on macOS the engine draws its own bar inside the program's bounds",
    "View.tabViewStyle": "leave it out; on macOS the engine keeps TabView's default style",
    "View.textContentType": "leave it out; the engine passes content types to the keyboard only on iOS",
    "ToggleStyle.checkbox": "leave the toggle style out, or use .switch or .button",
    "PickerStyle.radioGroup": "use .segmented, .menu or .inline",
    "PrimitiveButtonStyle.link": "use .plain or .borderless",
    "TextFieldStyle.squareBorder": "use .roundedBorder or .plain",
    "ListStyle.bordered": "use .inset, .plain or .sidebar",
    "DatePickerStyle.field": "use .compact or .graphical",
    "DatePickerStyle.stepperField": "use .compact or .graphical",
    "MenuButton": "use Menu",
    "View.horizontalRadioGroupLayout": "use .pickerStyle(.segmented)",
    "View.pointerStyle": "leave it out",
    "View.focusSection": "leave it out",
    "View.modifierKeyAlternate": "leave it out",
    "View.alternatingRowBackgrounds": "leave it out",
    "View.dialogSeverity": "leave it out",
]

let formRowGroupAPIs = Set(["Group.init", "Section.init", "DisclosureGroup.init"].flatMap { swiftUIAPIsByName[$0]?.map(\.id) ?? [] }).union([asyncImageAPI])
