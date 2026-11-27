import Foundation
import SwiftParser
import SwiftSyntax

public enum ParameterKind: String, Sendable {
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

    public var isControl: Bool {
        self == .action || isBinding
    }

    public var isBinding: Bool {
        self == .boolBinding || self == .stringBinding || self == .intBinding || self == .doubleBinding
    }
}

public struct APIParameter: Sendable, Equatable {
    public let label: String?
    public let kind: ParameterKind
    public let isOptional: Bool
    public let defaultText: String?
    public var valueType: String? = nil
    public var group: String? = nil
    public var isSet = false
    public var isResourceBundle = false

    public var isSupported: Bool {
        kind != .unsupportedConcrete && kind != .unsupportedGeneric && kind != .unsupportedBuilder && kind != .unsupportedRange
    }

    public var acceptsDates: Bool {
        kind == .plottable && group.map(datePlottableGroups.contains) == true
    }
}

private let datePlottableGroups: Set<String> = ["X", "Y"]

public enum APIResult: String, Sendable {
    case text
    case image
    case view
    case chartContent
    case value
}

public struct APIVersion: Sendable, Hashable, Comparable {
    public let major: Int
    public let minor: Int

    public init(_ major: Int, _ minor: Int) {
        self.major = major
        self.minor = minor
    }

    public static func < (first: APIVersion, second: APIVersion) -> Bool {
        (first.major, first.minor) < (second.major, second.minor)
    }
}

public let minimumAPIVersion = APIVersion(26, 0)

public struct APIEntry: Sendable, Equatable {
    public let owner: String
    public let name: String
    public let parameters: [APIParameter]
    public let result: APIResult
    public var isUnderSameTypeRequirement = false
    public var isDisfavored = false
    public var module = ""
    public var valueType: String?
    public var hasReceiver = false
    public var isStaticMember = false
    public var isProperty = false
    public var introduced: APIVersion?
    public var platforms: Availability?

    public init(owner: String, name: String, parameters: [APIParameter], result: APIResult, isDisfavored: Bool = false) {
        self.owner = owner
        self.name = name
        self.parameters = parameters
        self.result = result
        self.isDisfavored = isDisfavored
    }

    public var isInitializer: Bool {
        name == "init"
    }

    public var isCallable: Bool {
        !isUnderSameTypeRequirement
            && parameters.allSatisfy { ($0.isSupported || $0.defaultText != nil) && $0.label?.hasPrefix("_") != true }
            && !parameters.contains { $0.isSupported && $0.isOptional && $0.defaultText != nil && $0.defaultText != "nil" }
    }

    var signature: String {
        let shape = parameters.map {
            "\($0.label ?? "_"):\($0.kind.rawValue):\($0.valueType ?? ""):\($0.group ?? ""):\($0.isOptional):\($0.defaultText ?? "")"
        }
        return "\(owner).\(name)(\(shape.joined(separator: ","))) \(isUnderSameTypeRequirement) \(hasReceiver) \(isProperty)"
    }
}

private let softDeprecationVersion = "100000"
private let excludedViewTypes: Set<String> = [
    "DefaultDocumentGroupLaunchActions",
    "HSplitView",
    "NavigationLink",
    "NavigationSplitView",
    "NavigationStack",
    "NavigationView",
    "NewDocumentButton",
    "RenameButton",
    "SecureField",
    "SettingsLink",
    "ShareLink",
    "TabView",
    "VSplitView",
    "WindowVisibilityToggle",
]
private let hangingStyleValues: [String: Set<String>] = [:]

private func crashesTheHost(_ entry: APIEntry) -> Bool {
    switch (entry.owner, entry.name) {
    case ("Slider", "init"): entry.parameters.contains { $0.label == "enabledBounds" }
    default: excludedValueMembers["\(entry.owner).\(entry.name)"] != nil
    }
}

public let maximumLineLimit = 50

public let excludedValueMembers: [String: String] = [
    "Font.custom": "use a text style such as .title2, or .system(size:weight:design:)",
]

public let orderedNumberParameters: [String: [String]] = [
    "GridItem.Size.adaptive": ["minimum", "maximum"],
    "GridItem.Size.flexible": ["minimum", "maximum"],
]

public let excludedModifierPrefixes = [
    "allowsWindowActivationEvents",
    "chartForegroundStyleScale",
    "chartSymbolSizeScale",
    "chartXScale",
    "chartYScale",
    "chartZAxisLabel",
    "containerBackground",
    "containerRelativeFrame",
    "defaultTabBarPlacement",
    "dialogPreventsAppTermination",
    "dismissalConfirmationDialog",
    "gridCellColumns",
    "handGestureShortcut",
    "interactiveDismissDisabled",
    "keyboardShortcut",
    "navigationBar",
    "navigationDestination",
    "navigationSplitView",
    "navigationSubtitle",
    "navigationTitle",
    "navigationViewStyle",
    "onOpenURL",
    "persistentSystemOverlays",
    "pointerVisibility",
    "preferredColorScheme",
    "presentation",
    "presentedWindow",
    "searchPresentation",
    "searchSuggestions",
    "searchToolbar",
    "tabBar",
    "tabViewSearchActivation",
    "tabViewSidebar",
    "tabViewStyle",
    "toolbar",
    "touchBar",
    "window",
]

private let initializersTakingViews: Set<String> = ["Section"]

public let modifiersTakingOptionalViews: Set<String> = ["listRowBackground"]

public let modifiersActingOnTheNearestStack: Set<String> = [
    "navigationBarBackButtonHidden",
    "navigationBarTitleDisplayMode",
]

public let modifiersActingOnTheNearestPresentation: Set<String> = [
    "interactiveDismissDisabled",
    "presentationCornerRadius",
    "presentationDetents",
    "presentationDragIndicator",
]

public let nativeModifiersOnIOS: Set<String> = [
    "interactiveDismissDisabled",
    "navigationBarBackButtonHidden",
    "navigationBarTitleDisplayMode",
    "presentationCornerRadius",
    "presentationDetents",
    "presentationDragIndicator",
    "tabViewStyle",
]

func cleanedInterface(_ text: String) -> String {
    var result = text.replacingOccurrences(of: "[A-Za-z_][A-Za-z0-9_]*::", with: "", options: .regularExpression)
    for module in ["SwiftUICore", "SwiftUI", "Charts", "Swift", "CoreFoundation", "Foundation", "_Concurrency"] {
        result = result.replacingOccurrences(of: "\\b\(module)\\.(?=[A-Z])", with: "", options: .regularExpression)
    }
    return result
}

func flattened(_ items: some Sequence<CodeBlockItemSyntax>) -> [DeclSyntax] {
    items.flatMap { item -> [DeclSyntax] in
        guard case .decl(let declaration) = item.item else { return [] }
        return flattened(declaration)
    }
}

private func flattened(_ declaration: DeclSyntax) -> [DeclSyntax] {
    guard let conditional = declaration.as(IfConfigDeclSyntax.self) else { return [declaration] }
    guard let first = conditional.clauses.first, case .statements(let items)? = first.elements else { return [] }
    return flattened(items)
}

private func flattenedMembers(_ block: MemberBlockSyntax) -> [DeclSyntax] {
    block.members.flatMap { member -> [DeclSyntax] in
        guard let conditional = member.decl.as(IfConfigDeclSyntax.self) else { return [member.decl] }
        guard let first = conditional.clauses.first, case .decls(let members)? = first.elements else { return [] }
        return members.map(\.decl)
    }
}

private let fixingSameTypes: Set<String> = ["Text", "Image", "EmptyView", "Never", "Label<Text, Image>"]

let accessibilityAttachmentResult = "ModifiedContent<Self, AccessibilityAttachmentModifier>"
let acceptedAccessibilityModifiers: Set<String> = ["accessibilityLabel", "accessibilityHint", "accessibilityValue", "accessibilityHidden", "accessibilityAddTraits"]

private func trimmed(_ node: some SyntaxProtocol) -> String {
    node.trimmedDescription
}

public enum InterfacePlatform: String, Sendable, CaseIterable {
    case macOS
    case iOS

    var platformsThatDecide: [String] {
        ["*", rawValue, "anyAppleOS"]
    }
}

func isAvailable(_ attributes: AttributeListSyntax, on platform: InterfacePlatform = .macOS) -> Bool {
    for attribute in attributes {
        let text = trimmed(attribute).replacingOccurrences(of: " ", with: "")
        if text.hasPrefix("@_spi") { return false }
        guard text.hasPrefix("@available(") else { continue }
        let details = text.dropFirst("@available(".count)
        guard let decider = platform.platformsThatDecide.first(where: { details.hasPrefix("\($0),") }) else { continue }
        let terms = details.dropFirst(decider.count + 1).split(separator: ",")
        if terms.contains(where: { $0 == "unavailable" || $0 == "deprecated" || $0.hasPrefix("unavailable)") || $0.hasPrefix("deprecated)") }) {
            return false
        }
        if let deprecation = terms.first(where: { $0.hasPrefix("deprecated:") }),
           !deprecation.dropFirst("deprecated:".count).hasPrefix(softDeprecationVersion) {
            return false
        }
    }
    return true
}

private func version(_ text: Substring) -> APIVersion? {
    let parts = text.prefix { $0.isNumber || $0 == "." }.split(separator: ".").compactMap { Int($0) }
    guard let major = parts.first else { return nil }
    return APIVersion(major, parts.dropFirst().first ?? 0)
}

private func shorthandVersion(of platform: String, in arguments: Substring) -> APIVersion? {
    for argument in arguments.split(separator: ",") where argument.hasPrefix(platform) {
        let rest = argument.dropFirst(platform.count)
        guard rest.first?.isNumber == true else { continue }
        return version(rest)
    }
    return nil
}

private func introducedVersion(of platform: String, in arguments: Substring) -> APIVersion? {
    guard arguments.hasPrefix("\(platform),"), let range = arguments.range(of: "introduced:") else { return nil }
    return version(arguments[range.upperBound...])
}

private func statedVersion(_ attributes: AttributeListSyntax, on platform: InterfacePlatform) -> APIVersion? {
    var newest: APIVersion?
    for attribute in attributes {
        let text = trimmed(attribute).replacingOccurrences(of: " ", with: "")
        guard text.hasPrefix("@available(") else { continue }
        let arguments = text.dropFirst("@available(".count)
        let found = introducedVersion(of: "anyAppleOS", in: arguments)
            ?? shorthandVersion(of: "anyAppleOS", in: arguments)
            ?? introducedVersion(of: platform.rawValue, in: arguments)
            ?? shorthandVersion(of: platform.rawValue, in: arguments)
        if let found, newest.map({ found > $0 }) != false {
            newest = found
        }
    }
    return newest
}

func introducedAfterTheMinimum(_ node: some SyntaxProtocol, on platform: InterfacePlatform = .macOS) -> APIVersion? {
    var newest: APIVersion?
    var current: Syntax? = Syntax(node)
    while let syntax = current {
        if let stated = syntax.asProtocol(WithAttributesSyntax.self).flatMap({ statedVersion($0.attributes, on: platform) }),
           newest.map({ stated > $0 }) != false {
            newest = stated
        }
        current = syntax.parent
    }
    return newest.flatMap { $0 > minimumAPIVersion ? $0 : nil }
}

func newer(_ first: APIVersion?, _ second: APIVersion?) -> APIVersion? {
    guard let first else { return second }
    guard let second else { return first }
    return max(first, second)
}

let shapeStyleColorType = "ShapeStyleColor"
let shapeStyleType = "AnyShapeStyleValue"
let colorStyleType = "ColorStyleValue"
private let computedValueTypes: Set<String> = ["Font", "Color", "Angle", "UnitPoint", "Gradient", "GridItem", "GridItem.Size", "Animation", "AnyTransition", "ContentTransition", "EdgeInsets", "MarkDimension"]
public let computedOnlyValueTypes: Set<String> = ["Gradient", "GridItem", "GridItem.Size", "EdgeInsets"]
public let shapeProtocols: Set<String> = ["Shape", "InsettableShape"]
private let shapeViewResults = ["_ShapeView<", "StrokeShapeView<", "StrokeBorderShapeView<"]
private let shapeStyleRequirementPrefix = "whereSelf=="
private let lifecycleActionAPIs: Set<String> = ["View.onAppear", "View.onDisappear"]
private let actionAPIs: Set<String> = lifecycleActionAPIs.union(["Button.init", "View.onTapGesture", "View.onLongPressGesture", "View.onSubmit"])

private func withoutFunctionParentheses(_ type: String) -> String {
    guard type.hasPrefix("("), type.hasSuffix(")"), type.contains("->") else { return type }
    var depth = 0
    for (offset, character) in type.enumerated() {
        if character == "(" { depth += 1 }
        if character == ")" { depth -= 1 }
        if depth == 0, offset < type.count - 1 { return type }
    }
    return String(type.dropFirst().dropLast())
}

extension APIEntry {
    public var runsItsActionWithoutAUser: Bool {
        lifecycleActionAPIs.contains("\(owner).\(name)")
    }
}
private let imageOwner = "Image"

private func concreteResult(of owner: String) -> APIResult {
    switch owner {
    case "Text": .text
    case imageOwner: .image
    default: .view
    }
}

private func ownsModifiers(_ owner: String) -> Bool {
    owner == "View" || owner == "Text" || owner == imageOwner || owner == "ChartContent" || shapeProtocols.contains(owner)
}
private let bindingOwners: [String: Set<ParameterKind>] = [
    "TextField": [.stringBinding],
    "TextEditor": [.stringBinding],
    "Toggle": [.boolBinding],
    "Slider": [.doubleBinding],
    "Stepper": [.intBinding, .doubleBinding],
]
private let scalarTypes: Set<String> = ["String", "Double", "CGFloat", "Int", "Bool", "LocalizedStringKey"]

private struct GenericContext {
    var constraints: [String: [String]] = [:]
    var valueTypes: Set<String> = []
    var styleProtocols: Set<String> = []
    var insettableShapeProtocols: Set<String> = ["InsettableShape"]

    mutating func add(_ clause: GenericParameterClauseSyntax?) {
        for parameter in clause?.parameters ?? [] {
            let name = parameter.name.text
            constraints[name, default: []] += parameter.inheritedType.map { [trimmed($0)] } ?? []
        }
    }

    mutating func add(_ clause: GenericWhereClauseSyntax?) {
        for requirement in clause?.requirements ?? [] {
            if case .conformanceRequirement(let conformance) = requirement.requirement {
                constraints[trimmed(conformance.leftType), default: []].append(trimmed(conformance.rightType))
            }
        }
    }

    func isGeneric(_ name: String) -> Bool {
        constraints[name] != nil
    }

    func requires(_ name: String, _ conformance: String) -> Bool {
        constraints[name]?.contains(conformance) == true
    }

    func isInsettableShape(_ type: String) -> Bool {
        if type.hasPrefix("some ") { return insettableShapeProtocols.contains(String(type.dropFirst("some ".count))) }
        return constraints[type]?.contains(where: insettableShapeProtocols.contains) == true
    }

    func isRangeExpression(_ type: String) -> Bool {
        type.hasPrefix("some RangeExpression") || requires(type, "RangeExpression")
    }
}

private func styleProtocol(of type: String, context: GenericContext) -> String? {
    context.constraints[type]?.first { context.styleProtocols.contains($0) }
}

private let setElementTypes: Set<String> = ["PresentationDetent"]

private func arrayElement(of type: String, context: GenericContext) -> String? {
    if type.hasPrefix("Set<"), type.hasSuffix(">") {
        let element = String(type.dropFirst(4).dropLast())
        return context.valueTypes.contains(element) && setElementTypes.contains(element) ? element : nil
    }
    guard type.hasPrefix("["), type.hasSuffix("]") else { return nil }
    let element = String(type.dropFirst().dropLast())
    return context.valueTypes.contains(element) && computedValueTypes.contains(element) ? element : nil
}

private func valueType(of type: String, context: GenericContext) -> String? {
    if let element = arrayElement(of: type, context: context) { return element }
    let wrapped = type.hasSuffix("?") ? String(type.dropLast()) : type
    if let style = styleProtocol(of: type, context: context) { return style }
    if wrapped == "some ShapeStyle" { return shapeStyleType }
    if context.requires(wrapped, "ShapeStyle") {
        if context.requires(wrapped, "Hashable") { return shapeStyleColorType }
        return type.hasSuffix("?") ? colorStyleType : shapeStyleType
    }
    return context.valueTypes.contains(wrapped) && !scalarTypes.contains(wrapped) ? wrapped : nil
}

private func kind(of type: String, attributes: String, context: GenericContext) -> (ParameterKind, Bool) {
    if styleProtocol(of: type, context: context) != nil {
        return (.styleValue, false)
    }
    if arrayElement(of: type, context: context) != nil {
        return (.valueArray, false)
    }
    if valueType(of: type, context: context) != nil {
        return (.value, type.hasSuffix("?"))
    }
    if context.isInsettableShape(type) {
        return (.insettableShape, false)
    }
    if context.isRangeExpression(type) {
        return (.unsupportedRange, false)
    }
    if type == "some Shape" || context.requires(type, "Shape") {
        return (.shape, false)
    }
    if type == "some View" || context.requires(type, "View") {
        return (.viewValue, false)
    }
    if type.hasPrefix("some ") {
        return (.unsupportedGeneric, false)
    }
    if type.hasSuffix("?") {
        let (wrapped, _) = kind(of: withoutFunctionParentheses(String(type.dropLast())), attributes: attributes, context: context)
        return (wrapped, true)
    }
    let bareType = type
        .replacingOccurrences(of: "@escaping ", with: "")
        .replacingOccurrences(of: "@MainActor ", with: "")
        .replacingOccurrences(of: "@Sendable ", with: "")
    if bareType.hasPrefix("()->") || bareType.hasPrefix("() ->") {
        let result = bareType.components(separatedBy: "->").last?.trimmingCharacters(in: .whitespaces) ?? ""
        let builders = builderNames(in: attributes)
        if !builders.isEmpty {
            if context.requires(result, "View"), !builders.isDisjoint(with: viewBuilderNames) { return (.viewBuilder, false) }
            if context.requires(result, "ChartContent"), !builders.isDisjoint(with: chartBuilderNames) { return (.chartBuilder, false) }
            return (.unsupportedBuilder, false)
        }
        return (result == "Void" || result == "()" ? .action : .unsupportedConcrete, false)
    }
    if context.isGeneric(type) {
        return (context.requires(type, "StringProtocol") ? .string : .unsupportedGeneric, false)
    }
    if let group = plottableGroup(of: type, context: context) {
        return (group.isEmpty ? .unsupportedGeneric : .plottable, false)
    }
    switch type {
    case "String": return (.string, false)
    case "LocalizedStringKey": return (.localizedKey, false)
    case "LocalizedStringResource", "Foundation.LocalizedStringResource": return (.localizedResource, false)
    case "Double", "TimeInterval": return (.double, false)
    case "CGFloat": return (.cgFloat, false)
    case "Int": return (.int, false)
    case "Bool": return (.bool, false)
    case "Binding<Bool>": return (.boolBinding, false)
    case "Binding<String>": return (.stringBinding, false)
    case "Binding<Int>": return (.intBinding, false)
    case "Binding<Double>": return (.doubleBinding, false)
    case "ClosedRange<Int>": return (.intRange, false)
    case "ClosedRange<Double>": return (.doubleRange, false)
    case "(x: CGFloat, y: CGFloat, z: CGFloat)": return (.axis, false)
    default: return (.unsupportedConcrete, false)
    }
}

private let viewCompatibleProtocols: Set<String> = ["View", "Equatable", "Hashable", "Sendable"]
private let viewBuilderNames: Set<String> = ["ViewBuilder", "ContentBuilder"]
private let chartBuilderNames: Set<String> = ["ChartContentBuilder", "ContentBuilder"]

private func builderNames(in attributes: String) -> Set<String> {
    let names = attributes.split(whereSeparator: \.isWhitespace).compactMap { token -> String? in
        guard token.hasPrefix("@") else { return nil }
        let name = token.dropFirst().prefix { $0.isLetter || $0.isNumber || $0 == "_" }
        return name.hasSuffix("Builder") ? String(name) : nil
    }
    return Set(names)
}

private let opaquePlottableGroup = "OpaquePlottable"

private func plottableGroup(of type: String, context: GenericContext) -> String? {
    guard type.hasPrefix("PlottableValue<"), type.hasSuffix(">") else { return nil }
    let argument = String(type.dropFirst("PlottableValue<".count).dropLast())
    if argument == "some Plottable" { return opaquePlottableGroup }
    return context.requires(argument, "Plottable") ? argument : ""
}

private let specializedConformances: Set<String> = ["BinaryFloatingPoint", "Strideable"]
private let numberConformances: [(type: String, conformances: Set<String>)] = [
    ("Int", ["Strideable", "Comparable", "Equatable", "Hashable", "Numeric", "SignedNumeric", "BinaryInteger", "SignedInteger", "FixedWidthInteger"]),
    ("Double", ["Strideable", "Comparable", "Equatable", "Hashable", "Numeric", "SignedNumeric", "FloatingPoint", "BinaryFloatingPoint"]),
]

private func specializations(of clause: GenericParameterClauseSyntax?, context: GenericContext) -> [[String: String]] {
    var result: [[String: String]] = [[:]]
    for name in clause?.parameters.map(\.name.text) ?? [] {
        let required = Set(context.constraints[name] ?? [])
        guard !required.isDisjoint(with: specializedConformances) else { continue }
        let strideRequired = Set(context.constraints["\(name).Stride"] ?? [])
        let types = numberConformances.filter { required.union(strideRequired).isSubset(of: $0.conformances) }.map(\.type)
        guard !types.isEmpty else { continue }
        result = result.flatMap { partial in types.map { partial.merging([name: $0]) { $1 } } }
    }
    return result
}

private func substituted(_ type: String, _ substitutions: [String: String]) -> String {
    substitutions.reduce(type) { text, substitution in
        text.replacingOccurrences(of: "\\b\(substitution.key)(\\.Stride)?\\b", with: substitution.value, options: .regularExpression)
    }
}

private func parameters(
    _ clause: FunctionParameterClauseSyntax,
    context: GenericContext,
    substitutions: [String: String] = [:],
    takesViews: Bool = false,
    takesOptionalViews: Bool = false
) -> [APIParameter] {
    clause.parameters.map { parameter in
        let type = substituted(trimmed(parameter.type), substitutions)
        let (foundKind, isOptional) = kind(
            of: type,
            attributes: trimmed(parameter.attributes),
            context: context
        )
        let parameterKind = foundKind == .viewValue && (!takesViews || (isOptional && !takesOptionalViews)) ? .unsupportedGeneric : foundKind
        let label = parameter.firstName.text == "_" ? nil : parameter.firstName.text
        return APIParameter(
            label: label,
            kind: parameterKind,
            isOptional: isOptional,
            defaultText: parameter.defaultValue.map { trimmed($0.value) },
            valueType: valueType(of: type, context: context),
            group: parameterKind == .plottable ? plottableGroup(of: type, context: context) : nil,
            isSet: parameterKind == .valueArray && type.hasPrefix("Set<"),
            isResourceBundle: resourceBundleTypes.contains(type)
        )
    }
}

private let resourceBundleTypes: Set<String> = ["Bundle?", "Foundation.Bundle?", "Foundation::Bundle?"]

private func isDisfavored(_ attributes: AttributeListSyntax) -> Bool {
    trimmed(attributes).contains("@_disfavoredOverload")
}

private func isPublic(_ modifiers: DeclModifierListSyntax) -> Bool {
    modifiers.contains { $0.name.text == "public" }
}

private func hasEffects(_ specifiers: FunctionEffectSpecifiersSyntax?) -> Bool {
    specifiers?.asyncSpecifier != nil || specifiers?.throwsClause != nil
}

private struct ViewType {
    var genericParameters: [String]
    var constraints: GenericContext
}

public struct InterfaceReader {
    private var viewTypes: [String: ViewType] = [:]
    private var chartContentTypes: Set<String> = []
    private var modules: [SyntaxIdentifier: String] = [:]
    private var pendingStructs: [StructDeclSyntax] = []
    private var pendingExtensions: [ExtensionDeclSyntax] = []
    private var pendingProtocols: [ProtocolDeclSyntax] = []
    private var pendingEnums: [EnumDeclSyntax] = []
    private var pendingStyleFunctions: [(node: ExtensionDeclSyntax, concreteType: String)] = []
    public private(set) var entries: [APIEntry] = []
    public private(set) var concreteMethods: [String: [String]] = [:]
    public private(set) var viewMemberNames: [String] = []
    public private(set) var chartsViewMemberNames: [String] = []
    public private(set) var values: [String: [String]] = [:]
    public private(set) var shapeStyleTypes: [String: String] = [:]
    public private(set) var shapeTypes: [String: Bool] = [:]
    public private(set) var styleValues: [String: [String]] = [:]
    private var declaredStyleValues: [String: Set<String>] = [:]
    private var styleProtocols: Set<String> = []
    private var insettableShapeProtocols: Set<String> = ["InsettableShape"]
    private var declaredValues: [String: Set<String>] = [:]
    private var ambiguousShapeStyles: Set<String> = []
    public private(set) var valueAvailability: [String: [String: APIVersion]] = [:]
    public private(set) var shapeStyleConformers: Set<String> = []
    public private(set) var optionSetTypes: Set<String> = []
    public private(set) var firstClassValueTypes: Set<String> = []

    private var valueTypeNames: Set<String> {
        Set(declaredValues.keys).union(computedOnlyValueTypes)
    }
    public private(set) var typeAvailability: [String: APIVersion] = [:]
    public private(set) var declaredTypes: Set<String> = []

    public let platform: InterfacePlatform

    public init(platform: InterfacePlatform = .macOS) {
        self.platform = platform
    }

    public mutating func read(_ interfaces: [String], modules names: [String] = []) {
        for (index, interface) in interfaces.enumerated() {
            let tree = Parser.parse(source: cleanedInterface(interface))
            let module = index < names.count ? names[index] : ""
            for declaration in flattened(tree.statements) {
                modules[declaration.id] = module
                if let node = declaration.as(StructDeclSyntax.self) {
                    pendingStructs.append(node)
                } else if let node = declaration.as(ExtensionDeclSyntax.self) {
                    pendingExtensions.append(node)
                } else if let node = declaration.as(ProtocolDeclSyntax.self) {
                    pendingProtocols.append(node)
                } else if let node = declaration.as(EnumDeclSyntax.self) {
                    pendingEnums.append(node)
                }
            }
        }
        for node in pendingStructs {
            collectValues(in: DeclSyntax(node), prefix: "")
        }
        for node in pendingEnums {
            collectValues(in: DeclSyntax(node), prefix: "")
        }
        for node in pendingExtensions {
            collectValues(in: DeclSyntax(node), prefix: "")
        }
        addQualifiedColorStyles()
        styleProtocols = Set(pendingProtocols.filter { node in
            node.name.text.hasSuffix("Style") && node.name.text != "ShapeStyle" && ["SwiftUI", "SwiftUICore"].contains(modules[DeclSyntax(node).id] ?? "")
        }.map(\.name.text))
        insettableShapeProtocols.formUnion(pendingProtocols.filter { node in
            node.inheritanceClause?.inheritedTypes.contains { trimmed($0.type) == "InsettableShape" } == true
        }.map(\.name.text))
        findViewTypes()
        findChartContentTypes()
        findShapeStyleConformers()
        collectEntries()
        collectValueEntries()
        collectStyleFunctions()
        collectConcreteMethods()
        collectViewMemberNames()
        entries = uniqueSortedEntries().map(withItsTypesAvailability)
        let used = Set(entries.filter(\.isCallable).flatMap(\.parameters).compactMap(\.valueType))
        values = declaredValues
            .filter { used.contains($0.key) }
            .mapValues { $0.sorted() }
        let pseudoValueTypes: Set<String> = [shapeStyleType, colorStyleType, shapeStyleColorType]
        let computedTypes = Set(entries.filter(\.isCallable).compactMap(\.valueType))
        firstClassValueTypes = Set(values.keys).union(computedTypes).subtracting(pseudoValueTypes).subtracting(shapeStyleConformers.subtracting(["Color"]))
        optionSetTypes.formIntersection(values.keys)
        styleValues = declaredStyleValues
            .filter { used.contains($0.key) && values[$0.key] == nil }
            .mapValues { names in names.sorted { $0.replacingOccurrences(of: "`", with: "") < $1.replacingOccurrences(of: "`", with: "") } }
    }

    private mutating func collectValues(in declaration: DeclSyntax, prefix: String) {
        if let node = declaration.as(StructDeclSyntax.self) {
            guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform) else { return }
            declaredTypes.insert(prefix + node.name.text)
            typeAvailability[prefix + node.name.text] = introducedAfterTheMinimum(node, on: platform)
            if inherits(node.inheritanceClause, "OptionSet") {
                optionSetTypes.insert(prefix + node.name.text)
            }
            collectValueMembers(node.memberBlock, type: prefix + node.name.text)
        } else if let node = declaration.as(EnumDeclSyntax.self) {
            guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform) else { return }
            declaredTypes.insert(prefix + node.name.text)
            typeAvailability[prefix + node.name.text] = introducedAfterTheMinimum(node, on: platform)
            collectValueMembers(node.memberBlock, type: prefix + node.name.text)
        } else if let node = declaration.as(ExtensionDeclSyntax.self), isAvailable(node.attributes, on: platform) {
            let owner = trimmed(node.extendedType)
            let requirement = node.genericWhereClause.map(trimmed) ?? ""
            let compact = requirement.replacingOccurrences(of: " ", with: "")
            if owner == "ShapeStyle", compact.hasPrefix(shapeStyleRequirementPrefix) {
                collectShapeStyles(node.memberBlock, concreteType: String(compact.dropFirst(shapeStyleRequirementPrefix.count)))
                pendingStyleFunctions.append((node, String(compact.dropFirst(shapeStyleRequirementPrefix.count))))
            } else if owner.hasSuffix("Style"), compact.hasPrefix(shapeStyleRequirementPrefix) {
                collectProtocolStyles(node.memberBlock, style: owner, concreteType: String(compact.dropFirst(shapeStyleRequirementPrefix.count)))
            } else if requirement.isEmpty {
                collectValueMembers(node.memberBlock, type: owner)
            }
        }
    }

    private mutating func collectShapeStyles(_ block: MemberBlockSyntax, concreteType: String) {
        for member in flattenedMembers(block) {
            guard let node = member.as(VariableDeclSyntax.self), isPublic(node.modifiers), isAvailable(node.attributes, on: platform),
                  node.modifiers.contains(where: { $0.name.text == "static" }) else { continue }
            for binding in node.bindings where binding.typeAnnotation.map({ trimmed($0.type) }) == concreteType {
                let name = trimmed(binding.pattern)
                guard !name.hasPrefix("_") else { continue }
                if let existing = shapeStyleTypes[name], existing != concreteType {
                    ambiguousShapeStyles.insert(name)
                }
                shapeStyleTypes[name] = concreteType
                declaredValues[shapeStyleType, default: []].insert(name)
                valueAvailability[shapeStyleType, default: [:]][name] = introducedAfterTheMinimum(node, on: platform)
                if concreteType == "Color" {
                    declaredValues[shapeStyleColorType, default: []].insert(name)
                    valueAvailability[shapeStyleColorType, default: [:]][name] = introducedAfterTheMinimum(node, on: platform)
                }
            }
        }
    }

    private mutating func collectProtocolStyles(_ block: MemberBlockSyntax, style: String, concreteType: String) {
        for member in flattenedMembers(block) {
            guard let node = member.as(VariableDeclSyntax.self), isPublic(node.modifiers), isAvailable(node.attributes, on: platform),
                  node.modifiers.contains(where: { $0.name.text == "static" }) else { continue }
            for binding in node.bindings where binding.typeAnnotation.map({ trimmed($0.type) }) == concreteType {
                let name = trimmed(binding.pattern)
                guard !name.hasPrefix("_"), hangingStyleValues[style]?.contains(name) != true else { continue }
                declaredStyleValues[style, default: []].insert(name)
                valueAvailability[style, default: [:]][name] = introducedAfterTheMinimum(node, on: platform)
            }
        }
    }

    private mutating func addQualifiedColorStyles() {
        for name in ambiguousShapeStyles {
            declaredValues[shapeStyleType]?.remove(name)
            declaredValues[shapeStyleColorType]?.remove(name)
            shapeStyleTypes[name] = nil
        }
        let colorStyles = shapeStyleTypes.filter { $0.value == "Color" }.keys
        for name in (declaredValues["Color"] ?? []).union(colorStyles) {
            declaredValues[shapeStyleType, default: []].insert("Color.\(name)")
            declaredValues[colorStyleType, default: []].insert("Color.\(name)")
            let introduced = newer(valueAvailability["Color"]?[name], valueAvailability[shapeStyleColorType]?[name])
            valueAvailability[shapeStyleType, default: [:]]["Color.\(name)"] = introduced
            valueAvailability[colorStyleType, default: [:]]["Color.\(name)"] = introduced
        }
    }

    private mutating func collectValueMembers(_ block: MemberBlockSyntax, type: String, resultType: String? = nil) {
        for member in flattenedMembers(block) {
            if member.is(StructDeclSyntax.self) || member.is(EnumDeclSyntax.self) {
                collectValues(in: member, prefix: "\(type).")
            } else if let node = member.as(EnumCaseDeclSyntax.self) {
                for element in node.elements where element.parameterClause == nil && isAvailable(node.attributes, on: platform) {
                    declaredValues[type, default: []].insert(element.name.text)
                    valueAvailability[type, default: [:]][element.name.text] = introducedAfterTheMinimum(node, on: platform)
                }
            } else if let node = member.as(VariableDeclSyntax.self), isPublic(node.modifiers), isAvailable(node.attributes, on: platform),
                      node.modifiers.contains(where: { $0.name.text == "static" }) {
                for binding in node.bindings {
                    let name = trimmed(binding.pattern)
                    let annotation = binding.typeAnnotation.map { trimmed($0.type) }
                    if !name.hasPrefix("_"), annotation == (resultType ?? type) || annotation == "Self" {
                        declaredValues[type, default: []].insert(name)
                        valueAvailability[type, default: [:]][name] = introducedAfterTheMinimum(node, on: platform)
                    }
                }
            }
        }
    }

    private func isExcludedViewType(_ name: String) -> Bool {
        excludedViewTypes.contains(name)
    }

    private mutating func findShapeTypes() {
        var insettable = Set<String>()
        var shapes = Set<String>()
        for node in pendingExtensions where node.genericWhereClause == nil {
            let owner = trimmed(node.extendedType)
            if inherits(node.inheritanceClause, "InsettableShape") { insettable.insert(owner) }
            if inherits(node.inheritanceClause, "Shape") { shapes.insert(owner) }
        }
        for node in pendingStructs where !node.name.text.hasPrefix("_") && isPublic(node.modifiers) && node.genericParameterClause == nil {
            let name = node.name.text
            let isInsettable = insettable.contains(name) || inherits(node.inheritanceClause, "InsettableShape")
            guard isInsettable || shapes.contains(name) || inherits(node.inheritanceClause, "Shape"),
                  !excludedViewTypes.contains(name), isAvailable(node.attributes, on: platform) else {
                continue
            }
            shapeTypes[name] = isInsettable
        }
    }

    private mutating func findViewTypes() {
        findShapeTypes()
        var conforming = Set(shapeTypes.keys)
        for node in pendingExtensions where inherits(node.inheritanceClause, "View") {
            conforming.insert(trimmed(node.extendedType))
        }
        for node in pendingStructs where !node.name.text.hasPrefix("_") && isPublic(node.modifiers) {
            guard conforming.contains(node.name.text) || inherits(node.inheritanceClause, "View"),
                  !isExcludedViewType(node.name.text) else {
                continue
            }
            var context = GenericContext()
            context.add(node.genericParameterClause)
            context.add(node.genericWhereClause)
            let names = node.genericParameterClause?.parameters.map(\.name.text) ?? []
            viewTypes[node.name.text] = ViewType(genericParameters: names, constraints: context)
        }
        for node in pendingExtensions where inherits(node.inheritanceClause, "View") {
            viewTypes[trimmed(node.extendedType)]?.constraints.add(node.genericWhereClause)
        }
    }

    private mutating func findShapeStyleConformers() {
        for node in pendingStructs where isPublic(node.modifiers) && inherits(node.inheritanceClause, "ShapeStyle") {
            shapeStyleConformers.insert(node.name.text)
        }
        for node in pendingExtensions where node.genericWhereClause == nil && inherits(node.inheritanceClause, "ShapeStyle") {
            shapeStyleConformers.insert(trimmed(node.extendedType))
        }
    }

    private mutating func findChartContentTypes() {
        var conforming = Set<String>()
        for node in pendingExtensions where inherits(node.inheritanceClause, "ChartContent") && node.genericWhereClause == nil {
            conforming.insert(trimmed(node.extendedType))
        }
        for node in pendingStructs where !node.name.text.hasPrefix("_") && isPublic(node.modifiers) && node.genericParameterClause == nil {
            if conforming.contains(node.name.text) || inherits(node.inheritanceClause, "ChartContent") {
                chartContentTypes.insert(node.name.text)
            }
        }
    }

    private func requiresOtherContent(_ clause: GenericWhereClauseSyntax?, of type: ViewType) -> Bool {
        (clause?.requirements ?? []).contains { requirement in
            guard case .conformanceRequirement(let conformance) = requirement.requirement else { return false }
            let parameter = trimmed(conformance.leftType)
            return type.constraints.requires(parameter, "View") && !viewCompatibleProtocols.contains(trimmed(conformance.rightType))
        }
    }

    private func inherits(_ clause: InheritanceClauseSyntax?, _ name: String) -> Bool {
        clause?.inheritedTypes.contains { trimmed($0.type) == name } == true
    }

    private mutating func collectEntries() {
        for node in pendingStructs {
            guard isAvailable(node.attributes, on: platform) else { continue }
            let module = modules[DeclSyntax(node).id] ?? ""
            if let type = viewTypes[node.name.text] {
                var context = type.constraints
                context.valueTypes = valueTypeNames
                context.styleProtocols = styleProtocols
                context.insettableShapeProtocols = insettableShapeProtocols
                collectMembers(flattenedMembers(node.memberBlock), owner: node.name.text, context: context, module: module)
            } else if chartContentTypes.contains(node.name.text) {
                var context = GenericContext()
                context.valueTypes = valueTypeNames
                context.styleProtocols = styleProtocols
                context.insettableShapeProtocols = insettableShapeProtocols
                collectMembers(flattenedMembers(node.memberBlock), owner: node.name.text, context: context, module: module, result: .chartContent)
            }
        }
        for node in pendingExtensions where isAvailable(node.attributes, on: platform) {
            let owner = trimmed(node.extendedType)
            if let type = viewTypes[owner], requiresOtherContent(node.genericWhereClause, of: type) { continue }
            var context = viewTypes[owner]?.constraints ?? GenericContext()
            context.valueTypes = valueTypeNames
            context.styleProtocols = styleProtocols
            context.insettableShapeProtocols = insettableShapeProtocols
            context.add(node.genericWhereClause)
            let sameTypeRequirements = (node.genericWhereClause?.requirements ?? []).filter { requirement in
                if case .conformanceRequirement = requirement.requirement { return false }
                return true
            }
            let fixesGenerics = sameTypeRequirements.allSatisfy { requirement in
                guard case .sameTypeRequirement(let sameType) = requirement.requirement else { return false }
                return fixingSameTypes.contains(trimmed(sameType.rightType))
            }
            let isClassicTextLabel = sameTypeRequirements.count == 1
                && sameTypeRequirements.first.map { trimmed($0.requirement).replacingOccurrences(of: " ", with: "") } == "Label==Text"
            let module = modules[DeclSyntax(node).id] ?? ""
            let firstNew = entries.count
            if owner == "ChartContent" || chartContentTypes.contains(owner) {
                guard node.genericWhereClause == nil else { continue }
                collectMembers(flattenedMembers(node.memberBlock), owner: owner, context: context, module: module, result: .chartContent)
            } else if shapeProtocols.contains(owner) {
                if owner == "Shape", let shape = sameTypeShape(node.genericWhereClause) {
                    collectStaticShapeMembers(flattenedMembers(node.memberBlock), shape: shape, context: context, module: module)
                    continue
                }
                guard node.genericWhereClause == nil else { continue }
                collectMembers(flattenedMembers(node.memberBlock), owner: owner, context: context, module: module)
            } else {
                guard owner == "View" || viewTypes[owner] != nil else { continue }
                collectMembers(flattenedMembers(node.memberBlock), owner: owner, context: context, module: module)
            }
            if !sameTypeRequirements.isEmpty, !isClassicTextLabel {
                for index in firstNew..<entries.count where !fixesGenerics || !entries[index].isInitializer {
                    entries[index].isUnderSameTypeRequirement = true
                }
            }
        }
    }

    private func sameTypeShape(_ clause: GenericWhereClauseSyntax?) -> String? {
        guard let requirements = clause?.requirements, requirements.count == 1,
              case .sameTypeRequirement(let sameType) = requirements.first?.requirement,
              trimmed(sameType.leftType) == "Self" else {
            return nil
        }
        let shape = trimmed(sameType.rightType)
        return shapeTypes[shape] == nil ? nil : shape
    }

    private mutating func collectStaticShapeMembers(_ members: [DeclSyntax], shape: String, context: GenericContext, module: String) {
        for member in members {
            if let node = member.as(VariableDeclSyntax.self), node.modifiers.contains(where: { $0.name.text == "static" }),
               isPublic(node.modifiers), isAvailable(node.attributes, on: platform), node.bindings.count == 1,
               let name = node.bindings.first?.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
               let type = node.bindings.first?.typeAnnotation.map({ trimmed($0.type) }), type == shape || type == "Self" {
                var entry = APIEntry(owner: shape, name: name, parameters: [], result: .view)
                entry.isStaticMember = true
                entry.isProperty = true
                entry.module = module
                entry.introduced = introducedAfterTheMinimum(node, on: platform)
                entries.append(entry)
            } else if let node = member.as(FunctionDeclSyntax.self), node.modifiers.contains(where: { $0.name.text == "static" }),
                      isPublic(node.modifiers), isAvailable(node.attributes, on: platform), node.genericParameterClause == nil,
                      !hasEffects(node.signature.effectSpecifiers),
                      let result = node.signature.returnClause.map({ trimmed($0.type) }), result == shape || result == "Self" {
                var entry = APIEntry(
                    owner: shape,
                    name: node.name.text,
                    parameters: parameters(node.signature.parameterClause, context: context),
                    result: .view,
                    isDisfavored: isDisfavored(node.attributes)
                )
                entry.isStaticMember = true
                entry.module = module
                entry.introduced = introducedAfterTheMinimum(node, on: platform)
                entries.append(entry)
            }
        }
    }

    private mutating func collectMembers(
        _ members: [DeclSyntax],
        owner: String,
        context: GenericContext,
        module: String,
        result: APIResult? = nil
    ) {
        for member in members {
            let firstNew = entries.count
            if let node = member.as(InitializerDeclSyntax.self), owner != "View", owner != "ChartContent", !shapeProtocols.contains(owner) {
                collectInitializer(node, owner: owner, context: context, result: result ?? concreteResult(of: owner))
            } else if let node = member.as(FunctionDeclSyntax.self), ownsModifiers(owner) {
                collectMethod(node, owner: owner, context: context)
            }
            for index in firstNew..<entries.count {
                entries[index].module = module
                entries[index].introduced = introducedAfterTheMinimum(member, on: platform)
            }
        }
    }

    private func inheritedNames(_ clause: InheritanceClauseSyntax?) -> [String] {
        clause?.inheritedTypes.map { trimmed($0.type) } ?? []
    }

    private func methodNames(_ block: MemberBlockSyntax) -> [String] {
        flattenedMembers(block).compactMap { member in
            guard let node = member.as(FunctionDeclSyntax.self), isPublic(node.modifiers),
                  !node.name.text.hasPrefix("_"), !node.modifiers.contains(where: { $0.name.text == "static" }) else {
                return nil
            }
            let result = node.signature.returnClause.map { trimmed($0.type) } ?? ""
            if result.hasPrefix("some "), result != "some View" { return nil }
            return node.name.text
        }
    }

    private mutating func collectViewMemberNames() {
        var names = Set<String>()
        var chartsNames = Set<String>()
        for node in pendingExtensions where trimmed(node.extendedType) == "View" {
            let isCharts = modules[DeclSyntax(node).id] == "Charts"
            for member in flattenedMembers(node.memberBlock) {
                var found: [String] = []
                if let method = member.as(FunctionDeclSyntax.self), isPublic(method.modifiers) {
                    found = [method.name.text]
                } else if let property = member.as(VariableDeclSyntax.self), isPublic(property.modifiers) {
                    found = property.bindings.map { trimmed($0.pattern) }
                }
                if isCharts {
                    chartsNames.formUnion(found)
                } else {
                    names.formUnion(found)
                }
            }
        }
        viewMemberNames = names.sorted()
        chartsViewMemberNames = chartsNames.subtracting(names).sorted()
    }

    private mutating func collectConcreteMethods() {
        var parents: [String: Set<String>] = [:]
        for node in pendingProtocols {
            parents[node.name.text, default: []].formUnion(inheritedNames(node.inheritanceClause))
        }
        var conformances: [String: Set<String>] = [:]
        var names: [String: Set<String>] = [:]
        for node in pendingStructs {
            conformances[node.name.text, default: []].formUnion(inheritedNames(node.inheritanceClause))
            names[node.name.text, default: []].formUnion(methodNames(node.memberBlock))
        }
        for node in pendingExtensions {
            let owner = trimmed(node.extendedType)
            if node.genericWhereClause == nil {
                conformances[owner, default: []].formUnion(inheritedNames(node.inheritanceClause))
            }
            names[owner, default: []].formUnion(methodNames(node.memberBlock))
        }
        for type in viewTypes.keys where type != "Text" && type != imageOwner {
            var visited = Set<String>()
            var pending = Array(conformances[type] ?? [])
            while let next = pending.popLast() {
                if next != "View", visited.insert(next).inserted {
                    pending += parents[next] ?? []
                }
            }
            let found = visited.union([type]).flatMap { names[$0] ?? [] }
            if !found.isEmpty {
                concreteMethods[type] = Array(Set(found)).sorted()
            }
        }
    }

    private func limitingControls(_ parameters: [APIParameter], owner: String, name: String) -> [APIParameter] {
        parameters.map { parameter in
            let isAllowedAction = parameter.kind == .action && actionAPIs.contains("\(owner).\(name)")
            let isAllowedBinding = bindingOwners[owner]?.contains(parameter.kind) == true
            guard parameter.kind.isControl, !isAllowedAction, !isAllowedBinding else { return parameter }
            return APIParameter(
                label: parameter.label,
                kind: .unsupportedConcrete,
                isOptional: parameter.isOptional,
                defaultText: parameter.defaultText
            )
        }
    }

    private mutating func collectValueEntries() {
        var context = GenericContext()
        context.valueTypes = valueTypeNames
        context.styleProtocols = styleProtocols
        context.insettableShapeProtocols = insettableShapeProtocols
        let styleTables: Set<String> = [shapeStyleColorType, shapeStyleType, colorStyleType]
        var used = Set(entries.filter(\.isCallable).flatMap(\.parameters).compactMap(\.valueType))
        if !used.isDisjoint(with: styleTables) { used.insert("Color") }
        let valueTypes = used.union(computedOnlyValueTypes).intersection(valueTypeNames).intersection(computedValueTypes)
        for index in entries.indices where entries[index].result == .view && entries[index].isInitializer {
            if valueTypes.contains(entries[index].owner) {
                entries[index].valueType = entries[index].owner
            }
        }
        var blocks: [(owner: String, members: [DeclSyntax], module: String, isViewType: Bool)] = []
        for node in pendingStructs where valueTypes.contains(node.name.text) && isAvailable(node.attributes, on: platform) {
            blocks.append((node.name.text, flattenedMembers(node.memberBlock), modules[DeclSyntax(node).id] ?? "", viewTypes[node.name.text] != nil))
        }
        for node in pendingExtensions where node.genericWhereClause == nil && isAvailable(node.attributes, on: platform) {
            let owner = trimmed(node.extendedType)
            guard valueTypes.contains(owner) else { continue }
            blocks.append((owner, flattenedMembers(node.memberBlock), modules[DeclSyntax(node).id] ?? "", viewTypes[owner] != nil))
        }
        for block in blocks {
            for member in block.members {
                if let node = member.as(EnumDeclSyntax.self), valueTypes.contains("\(block.owner).\(node.name.text)") {
                    collectEnumCaseEntries(node, owner: "\(block.owner).\(node.name.text)", context: context, module: block.module)
                }
                let firstNew = entries.count
                if let node = member.as(FunctionDeclSyntax.self) {
                    collectValueFunction(node, owner: block.owner, context: context)
                } else if let node = member.as(InitializerDeclSyntax.self), !block.isViewType, node.genericParameterClause == nil {
                    collectInitializer(node, owner: block.owner, context: context, result: .value)
                    if entries.count > firstNew { entries[entries.count - 1].valueType = block.owner }
                }
                for index in firstNew..<entries.count {
                    entries[index].module = block.module
                    entries[index].introduced = introducedAfterTheMinimum(member, on: platform)
                }
            }
        }
    }

    private mutating func collectEnumCaseEntries(_ node: EnumDeclSyntax, owner: String, context: GenericContext, module: String) {
        guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform) else { return }
        for member in flattenedMembers(node.memberBlock) {
            guard let cases = member.as(EnumCaseDeclSyntax.self), isAvailable(cases.attributes, on: platform) else { continue }
            for element in cases.elements {
                guard let clause = element.parameterClause else { continue }
                let parameters = clause.parameters.map { parameter in
                    let type = trimmed(parameter.type)
                    let (parameterKind, isOptional) = kind(of: type, attributes: "", context: context)
                    let label = parameter.firstName.flatMap { $0.text == "_" ? nil : $0.text }
                    return APIParameter(
                        label: label,
                        kind: parameterKind,
                        isOptional: isOptional,
                        defaultText: parameter.defaultValue.map { trimmed($0.value) },
                        valueType: valueType(of: type, context: context)
                    )
                }
                var entry = APIEntry(owner: owner, name: element.name.text, parameters: parameters, result: .value)
                entry.valueType = owner
                entry.isStaticMember = true
                entry.module = module
                entry.introduced = introducedAfterTheMinimum(member, on: platform)
                entries.append(entry)
            }
        }
    }

    private mutating func collectStyleFunctions() {
        var context = GenericContext()
        context.valueTypes = valueTypeNames
        context.styleProtocols = styleProtocols
        context.insettableShapeProtocols = insettableShapeProtocols
        for (node, concreteType) in pendingStyleFunctions where viewTypes[concreteType] != nil && concreteType != "Color" {
            let module = modules[DeclSyntax(node).id] ?? ""
            for member in flattenedMembers(node.memberBlock) {
                guard let function = member.as(FunctionDeclSyntax.self), isPublic(function.modifiers), isAvailable(function.attributes, on: platform),
                      function.modifiers.contains(where: { $0.name.text == "static" }), function.genericParameterClause == nil,
                      !hasEffects(function.signature.effectSpecifiers),
                      let result = function.signature.returnClause.map({ trimmed($0.type) }), result == concreteType || result == "Self" else {
                    continue
                }
                var entry = APIEntry(
                    owner: concreteType,
                    name: function.name.text,
                    parameters: parameters(function.signature.parameterClause, context: context),
                    result: .value,
                    isDisfavored: isDisfavored(function.attributes)
                )
                entry.valueType = concreteType
                entry.isStaticMember = true
                entry.module = module
                entry.introduced = introducedAfterTheMinimum(member, on: platform)
                entries.append(entry)
            }
        }
    }

    private mutating func collectValueFunction(_ node: FunctionDeclSyntax, owner: String, context: GenericContext) {
        let name = node.name.text
        guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform), !name.hasPrefix("_"), node.genericParameterClause == nil,
              !hasEffects(node.signature.effectSpecifiers),
              let result = node.signature.returnClause.map({ trimmed($0.type) }), result == owner || result == "Self" else {
            return
        }
        var entry = APIEntry(
            owner: owner,
            name: name,
            parameters: parameters(node.signature.parameterClause, context: context),
            result: .value,
            isDisfavored: isDisfavored(node.attributes)
        )
        entry.valueType = owner
        entry.hasReceiver = !node.modifiers.contains { $0.name.text == "static" }
        entries.append(entry)
    }

    private mutating func collectInitializer(_ node: InitializerDeclSyntax, owner: String, context: GenericContext, result: APIResult) {
        guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform), node.optionalMark == nil,
              !hasEffects(node.signature.effectSpecifiers) else {
            return
        }
        var local = context
        local.add(node.genericParameterClause)
        local.add(node.genericWhereClause)
        for substitutions in specializations(of: node.genericParameterClause, context: local) {
            entries.append(
                APIEntry(
                    owner: owner,
                    name: "init",
                    parameters: limitingControls(
                        parameters(node.signature.parameterClause, context: local, substitutions: substitutions, takesViews: initializersTakingViews.contains(owner)),
                        owner: owner,
                        name: "init"
                    ),
                    result: result,
                    isDisfavored: isDisfavored(node.attributes)
                )
            )
        }
    }

    private mutating func collectMethod(_ node: FunctionDeclSyntax, owner: String, context: GenericContext) {
        let name = node.name.text
        guard isPublic(node.modifiers), isAvailable(node.attributes, on: platform), !name.hasPrefix("_"),
              !node.modifiers.contains(where: { $0.name.text == "static" }),
              !hasEffects(node.signature.effectSpecifiers),
              let result = node.signature.returnClause.map({ trimmed($0.type) }) else {
            return
        }
        let apiResult: APIResult
        switch (result, owner == "ChartContent") {
        case ("Text", false) where owner != imageOwner: apiResult = .text
        case (imageOwner, false) where owner == imageOwner: apiResult = .image
        case ("some View", false): apiResult = .view
        case (accessibilityAttachmentResult, false) where owner == "View" && acceptedAccessibilityModifiers.contains(name): apiResult = .view
        case ("some ChartContent", true): apiResult = .chartContent
        case (let shapeView, false) where shapeProtocols.contains(owner) && shapeViewResults.contains(where: shapeView.hasPrefix):
            apiResult = .view
        default: return
        }
        var local = context
        local.add(node.genericParameterClause)
        local.add(node.genericWhereClause)
        for substitutions in specializations(of: node.genericParameterClause, context: local) {
            entries.append(
                APIEntry(
                    owner: owner,
                    name: name,
                    parameters: limitingControls(
                        parameters(node.signature.parameterClause, context: local, substitutions: substitutions, takesViews: owner == "View", takesOptionalViews: owner == "View" && modifiersTakingOptionalViews.contains(name)),
                        owner: owner,
                        name: name
                    ),
                    result: apiResult,
                    isDisfavored: isDisfavored(node.attributes)
                )
            )
        }
    }

    private func hasBridgeableStyles(_ entry: APIEntry) -> Bool {
        let styles = entry.parameters.filter { $0.kind == .styleValue }
        guard let style = styles.first else { return true }
        let protocolName = style.valueType ?? ""
        return styles.count == 1 && style.defaultText == nil && declaredValues[protocolName] == nil
            && !(declaredStyleValues[protocolName] ?? []).isEmpty
    }

    private func withItsTypesAvailability(_ entry: APIEntry) -> APIEntry {
        var result = entry
        let types = [entry.owner, entry.valueType].compactMap { $0 } + entry.parameters.compactMap(\.valueType)
        for type in types {
            result.introduced = newer(result.introduced, typeAvailability[type])
        }
        return result
    }

    private func isKeptOnThisPlatform(_ entry: APIEntry) -> Bool {
        platform == .iOS && entry.owner == "View" && nativeModifiersOnIOS.contains(entry.name)
    }

    private mutating func uniqueSortedEntries() -> [APIEntry] {
        let callableNames = Set(entries.filter(\.isCallable).map { "\($0.owner).\($0.name)" })
        var seen = Set<String>()
        return entries
            .filter { !crashesTheHost($0) && hasBridgeableStyles($0) }
            .filter { callableNames.contains("\($0.owner).\($0.name)") }
            .filter { entry in isKeptOnThisPlatform(entry) || !excludedModifierPrefixes.contains { entry.owner == "View" && entry.name.hasPrefix($0) } }
            .sorted { ($0.signature, $0.introduced ?? minimumAPIVersion) < ($1.signature, $1.introduced ?? minimumAPIVersion) }
            .filter { seen.insert($0.signature).inserted }
    }
}
