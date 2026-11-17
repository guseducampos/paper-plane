import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func bound(_ api: ViewAPI, _ values: [ViewCallArgument]) -> [ViewCallArgument?]? {
        var remaining = values[...]
        var result: [ViewCallArgument?] = []
        for parameter in api.parameters {
            let next = remaining.first
            if let next, next.isTrailing,
               parameter.kind == .viewBuilder || parameter.kind == .chartBuilder || parameter.kind == .unsupportedBuilder
                || parameter.kind == .action {
                result.append(next)
                remaining = remaining.dropFirst()
            } else if let next, !next.isTrailing, next.label == parameter.label {
                result.append(next)
                remaining = remaining.dropFirst()
            } else if parameter.hasDefault {
                result.append(nil)
            } else {
                return nil
            }
        }
        return remaining.isEmpty ? result : nil
    }

    func isOnThisSystem(_ api: ViewAPI) -> Bool {
        if platform == .iOS, api.availability.isOnlyOnIOS, !iOSOnlyAPIsEnabled.contains("\(api.owner).\(api.name)") { return false }
        return isOnThisSystem(api.availability)
    }

    private func isOnThisSystem(_ availability: APIAvailability) -> Bool {
        guard let introduced = availability.version(on: platform) else { return false }
        return introduced <= system
    }

    func requireAvailable(_ api: ViewAPI, at: Int32) throws {
        let name = api.name == "init" ? api.owner : "\(api.owner).\(api.name)"
        try requireAvailable(api.availability, name: name, alternativeKey: name, at: at)
    }

    func requireAvailableValue(_ name: String, base: String? = nil, of type: String?, at: Int32) throws {
        guard let type else { return }
        let key = base == "Color" && (type == shapeStyleType || type == colorStyleType) ? "Color.\(name)" : name
        guard let availability = swiftUIValueAvailability[type]?[key] else { return }
        try requireAvailable(availability, name: ".\(name)", alternativeKey: "\(type).\(key)", at: at)
    }

    func unavailableOnPlatform(_ item: String, alternative: String?, at: Int32) -> ResolveAbort {
        failure(.unavailableOnPlatform, at: at, item: "\(item), which is unavailable on \(platform.rawValue)", alternative: alternative)
    }

    func leftOutOnMacOS(_ item: String, key: String, at: Int32) -> ResolveAbort? {
        let typeName = String(key.prefix { $0 != "." })
        let bareKey = key.hasPrefix("View.") ? String(key.dropFirst("View.".count)) : modifiersTakingValuesOf[typeName] ?? key
        guard platform == .macOS, leftOutOnMacOSThoughMacOSHasIt.contains(bareKey) else { return nil }
        return failure(
            .unsupportedMember,
            at: at,
            item: "\(item), which the engine leaves out on macOS",
            alternative: platformAlternatives[key] ?? platformAlternatives["View.\(bareKey)"] ?? "leave it out"
        )
    }

    var iOSOnlyAPIsEnabled: Set<String> {
        enabledIOSOnlyAPIs
    }

    func notYetSupportedOnIOS(_ item: String, at: Int32) -> ResolveAbort {
        failure(.unsupportedMember, at: at, item: "\(item), which is not yet supported on iOS", alternative: "use an API that macOS and iOS share")
    }

    private func requireAvailable(_ availability: APIAvailability, name: String, alternativeKey: String, at: Int32) throws {
        if availability.version(on: platform) == nil, let leftOut = leftOutOnMacOS(name, key: alternativeKey, at: at) {
            throw leftOut
        }
        guard let introduced = availability.version(on: platform) else {
            throw failure(
                .unavailableOnPlatform,
                at: at,
                item: "\(name), which is unavailable on \(platform.rawValue)",
                alternative: platformAlternatives[alternativeKey] ?? "use an API that \(platform.rawValue) has"
            )
        }
        if platform == .iOS, availability.isOnlyOnIOS, !iOSOnlyAPIsEnabled.contains(name), !iOSOnlyAPIsEnabled.contains(alternativeKey) {
            throw notYetSupportedOnIOS(name, at: at)
        }
        guard introduced > system else { return }
        throw unavailable(name, since: introduced, at: at)
    }

    private func unavailable(_ name: String, since introduced: SystemVersion, at: Int32) -> ResolveAbort {
        failure(
            .newerThanSystem,
            at: at,
            item: "\(name), which needs system version \(introduced.major).\(introduced.minor) or later",
            alternative: "this system runs \(system.major).\(system.minor), so use an API it has"
        )
    }

    func valueIndex(_ parameter: ViewAPIParameter, base: String?, name: String) -> Int? {
        guard let type = parameter.valueType, let names = swiftUIValues[type] else { return nil }
        if type == shapeStyleType || type == colorStyleType {
            switch base {
            case nil: return type == shapeStyleType ? names.firstIndex(of: name) : nil
            case "Color": return names.firstIndex(of: "Color.\(name)")
            default: return nil
            }
        }
        guard let index = names.firstIndex(of: name) else { return nil }
        guard let base else { return index }
        return base == type || (type == shapeStyleColorType && base == "Color") ? index : nil
    }

    private func score(_ parameter: ViewAPIParameter, _ value: ViewCallValue) -> Int? {
        switch (parameter.kind, value) {
        case (.value, .valueChoice):
            return scoreChoice(parameter, unifiedStyle(value, valueType: parameter.valueType) ?? value)
        case (.styleValue, .valueMember(nil, let name)):
            return valueIndex(parameter, base: nil, name: unbackticked(name)) != nil ? 3 : nil
        case (.value, .valueMember(let base, let name)):
            if valueIndex(parameter, base: base, name: name) != nil { return 3 }
            return parameter.valueType == shapeStyleColorType && base == nil ? 0 : nil
        case (.shape, .shapeExpression(let syntax)):
            return probeShape(syntax) ? 2 : nil
        case (.insettableShape, .shapeExpression(let syntax)):
            return probeShape(syntax, insettable: true) ? 3 : nil
        case (.shape, .valueMember(nil, let name)):
            return staticShapeProperty(name) != nil ? 2 : nil
        case (.insettableShape, .valueMember(nil, let name)):
            return staticShapeProperty(name).map { swiftUIShapeTypes[$0.owner] == true } == true ? 3 : nil
        case (.value, .valueExpression(let syntax)):
            if probeValueExpression(syntax, parameter: parameter) { return 2 }
            return takesStyleValues(parameter) && probeStyleExpression(syntax) ? 2 : nil
        case (.value, .arrayLiteral(let syntax)):
            guard let type = parameter.valueType, swiftUIOptionSetTypes.contains(type), let array = syntax.as(ArrayExprSyntax.self) else { return nil }
            return probes({ try self.optionSetNode(array, type: type) }) ? 2 : nil
        case (.valueArray, .arrayLiteral(let syntax)):
            guard let type = parameter.valueType else { return nil }
            return probes({ try self.expression(syntax, expected: .array(.swiftUIValue(type))) }) ? 2 : nil
        case (.valueArray, .resolved(let value)):
            guard case .array(let element) = solver.shallow(value.type), let type = parameter.valueType else { return nil }
            return solver.shallow(element) == .swiftUIValue(type) ? 2 : nil
        case (.value, .resolved(let value)):
            guard case .swiftUIValue(let type) = solver.shallow(value.type) else { return nil }
            return accepts(parameter.valueType, type) ? 2 : nil
        case (.cgFloat, .unboundedNumber), (.double, .unboundedNumber):
            return parameter.label.map(unboundedParameterLabels.contains) == true ? 2 : nil
        case (.viewValue, _): return viewArgumentScore(value)
        case (.unsupportedBuilder, .closure): return 0
        case (.unsupportedGeneric, .closure): return nil
        case (.unsupportedRange, .closedRange), (.unsupportedRange, .unbridged): return 0
        case (.unsupportedRange, _): return nil
        case (.unsupportedGeneric, _): return 0
        case (.localizedKey, .stringLiteral), (.localizedKey, .interpolatedLiteral): return 3
        case (.localizedResource, .stringLiteral), (.localizedResource, .interpolatedLiteral): return 1
        case (.localizedKey, .resolved(let value)): return solver.shallow(value.type) == localizedKeyType ? 3 : nil
        case (.localizedResource, .resolved(let value)): return solver.shallow(value.type) == localizedResourceType ? 3 : nil
        case (.string, .interpolatedLiteral), (.string, .stringLiteralChoice): return 2
        case (.localizedKey, .stringLiteralChoice): return 3
        case (.localizedResource, .stringLiteralChoice): return 1
        case (.action, .closure(let closure)): return closure.signature == nil ? 2 : nil
        case (.action, .resolved(let value)):
            if case .variable(let variable) = value.kind, nonEscapingParameters.contains(ObjectIdentifier(variable)) { return nil }
            guard case .function(let parameters, let result) = solver.shallow(value.type), parameters.isEmpty else { return nil }
            return solver.shallow(result) == .void ? 2 : nil
        case (.string, .stringLiteral): return 2
        case (.int, .integerLiteral): return 3
        case (.double, .integerLiteral), (.cgFloat, .integerLiteral), (.double, .floatLiteral), (.cgFloat, .floatLiteral): return 2
        case (.bool, .booleanLiteral): return 2
        case (.viewBuilder, .closure(let closure)), (.chartBuilder, .closure(let closure)): return closure.signature == nil ? 2 : nil
        case (.plottable, .plottable): return 2
        case (.string, .resolved(let value)): return solver.shallow(value.type) == .string ? 2 : nil
        case (.double, .resolved(let value)), (.cgFloat, .resolved(let value)):
            return solver.shallow(value.type) == .double || solver.isLiteralVariable(value.type) ? 2 : nil
        case (.int, .resolved(let value)):
            return solver.shallow(value.type) == .int || solver.isIntegerLiteralVariable(value.type) ? 2 : nil
        case (.bool, .resolved(let value)): return solver.shallow(value.type) == .bool ? 2 : nil
        case (.axis, .axisTuple): return 2
        case (.intRange, .closedRange(let syntax)): return probeRange(syntax, of: .int) ? 2 : nil
        case (.doubleRange, .closedRange(let syntax)): return probeRange(syntax, of: .double) ? 2 : nil
        case (.intBinding, .resolved(let value)): return isBinding(value, of: .int) ? 2 : nil
        case (.doubleBinding, .resolved(let value)): return isBinding(value, of: .double) ? 2 : nil
        case (.boolBinding, .resolved(let value)): return isBinding(value, of: .bool) ? 2 : nil
        case (.stringBinding, .resolved(let value)): return isBinding(value, of: .string) ? 2 : nil
        case (.boolBinding, .constantBinding(let syntax)), (.stringBinding, .constantBinding(let syntax)),
             (.intBinding, .constantBinding(let syntax)), (.doubleBinding, .constantBinding(let syntax)):
            return constantBindingScore(syntax, kind: parameter.kind)
        default: return nil
        }
    }

    private func constantBindingScore(_ syntax: ExprSyntax, kind: ViewParameterKind) -> Int? {
        guard let wrapped = boundValueType(kind), probes({ try expression(syntax, expected: .stateBox(wrapped)) }) else { return nil }
        let argument = syntax.as(FunctionCallExprSyntax.self)?.arguments.first?.expression
        return argument?.is(IntegerLiteralExprSyntax.self) == true && wrapped == .int ? 3 : 2
    }

    private func isBinding(_ value: Expr, of type: TypeRef) -> Bool {
        guard case .stateBox(let wrapped) = solver.shallow(value.type) else { return false }
        return solver.shallow(wrapped) == type
    }

    func match(_ api: ViewAPI, _ values: [ViewCallArgument]) -> (score: Int, isBlocked: Bool)? {
        guard let arguments = bound(api, values) else { return nil }
        let takesUnboundedNumbers = api.owner == "View" && api.name == "frame"
        if !takesUnboundedNumbers, arguments.contains(where: { if case .unboundedNumber? = $0?.value { true } else { false } }) {
            return nil
        }
        var total = 0
        var isBlocked = false
        for (parameter, argument) in zip(api.parameters, arguments) {
            guard let argument else { continue }
            guard let points = score(parameter, argument.value) else { return nil }
            total += points
            isBlocked = isBlocked || parameter.kind == .unsupportedGeneric || parameter.kind == .unsupportedBuilder || points == 0
        }
        return (total, isBlocked || !api.isCallable)
    }

    private func bestMatch(_ candidates: [ViewAPI], _ values: [ViewCallArgument]) -> ViewAPI? {
        let allMatches = candidates.compactMap { api in match(api, values).map { (api: api, match: $0) } }
        let favored = allMatches.filter { !$0.api.isDisfavored }
        let matches = favored.isEmpty ? allMatches : favored
        guard !matches.contains(where: \.match.isBlocked) else { return nil }
        let best = matches.map(\.match.score).max()
        let top = matches.filter { $0.match.score == best }
        let fewestParameters = top.map(\.api.parameters.count).min()
        let closest = top.filter { $0.api.parameters.count == fewestParameters }
        return closest.count == 1 ? closest[0].api : nil
    }

    func select(_ candidates: [ViewAPI], _ values: [ViewCallArgument], item: String, at: Int32) throws -> ViewAPI {
        let onThisSystem = candidates.filter(isOnThisSystem)
        guard let api = bestMatch(onThisSystem, values) ?? bestMatch(candidates, values) else {
            if let unknown = unknownStyle(candidates, values) {
                throw failure(unknown.code, at: unknown.position, item: unknown.item, alternative: unknown.alternative)
            }
            try explainMismatch(onThisSystem.isEmpty ? candidates : onThisSystem, values, item: item, at: at)
            throw failure(.unsupportedMember, at: at, item: item)
        }
        return api
    }

    private func affinity(_ parameter: ViewAPIParameter, _ value: ViewCallValue) -> Int {
        switch (parameter.kind, value) {
        case (.valueArray, .arrayLiteral): 2
        case (.value, .arrayLiteral): parameter.valueType.map(swiftUIOptionSetTypes.contains) == true ? 2 : 0
        case (.value, .valueExpression), (.value, .valueMember), (.value, .valueChoice): 2
        case (.viewBuilder, .closure), (.chartBuilder, .closure), (.action, .closure): 2
        case (.string, .stringLiteral), (.localizedKey, .stringLiteral), (.localizedKey, .interpolatedLiteral): 2
        case (.shape, .shapeExpression), (.insettableShape, .shapeExpression), (.viewValue, .viewExpression): 2
        default: 1
        }
    }

    private func spelling(of argument: ViewCallArgument) -> String {
        argument.syntax.is(ClosureExprSyntax.self) ? "" : " \(text(of: argument.syntax))"
    }

    private func labelsFit(_ api: ViewAPI, _ values: [ViewCallArgument]) -> Bool {
        var remaining = values[...]
        for parameter in api.parameters {
            if let next = remaining.first, next.isTrailing || next.label == parameter.label {
                remaining = remaining.dropFirst()
            } else if !parameter.hasDefault {
                return false
            }
        }
        return remaining.isEmpty
    }

    private func isSupported(_ kind: ViewParameterKind) -> Bool {
        switch kind {
        case .unsupportedConcrete, .unsupportedGeneric, .unsupportedRange, .unsupportedBuilder: false
        default: true
        }
    }

    private func explainMismatch(_ candidates: [ViewAPI], _ values: [ViewCallArgument], item: String, at: Int32) throws {
        let callee = item.hasSuffix(" arguments") ? String(item.dropLast(" arguments".count)) : item
        let bindable = candidates.compactMap { api in bound(api, values).map { (api: api, arguments: $0) } }
        guard !bindable.isEmpty else {
            if candidates.contains(where: { labelsFit($0, values) }) {
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "\(callee) with these arguments, whose parameter types the engine does not support yet",
                    alternative: "leave it out or write the view another way"
                )
            }
            let written = values.map { $0.isTrailing ? "{ }" : "\($0.label ?? "_"):" }.joined()
            let known = candidates.prefix(4).map { api in
                "(" + api.parameters.map { "\($0.label ?? "_"):" }.joined() + ")"
            }
            throw failure(
                .unsupportedMember,
                at: at,
                item: "\(callee) with arguments (\(written))",
                alternative: known.isEmpty ? nil : "use the labels of one of \(known.joined(separator: ", "))"
            )
        }
        var failures: [(index: Int, parameter: ViewAPIParameter)] = []
        for (api, arguments) in bindable {
            for (parameter, argument) in zip(api.parameters, arguments) {
                guard let argument, score(parameter, argument.value) == nil else { continue }
                if let index = values.firstIndex(where: { $0.syntax.id == argument.syntax.id }) {
                    failures.append((index, parameter))
                }
                break
            }
        }
        guard failures.count == bindable.count, let first = failures.first, failures.allSatisfy({ $0.index == first.index }) else {
            if failures.count < bindable.count {
                let blocking = bindable.lazy.compactMap { api, arguments in
                    zip(api.parameters, arguments).first { parameter, argument in argument != nil && !self.isSupported(parameter.kind) }?.1
                }.first
                if let blocking {
                    let place = blocking.isTrailing ? "trailing closure" : blocking.label.map { "argument \($0):" } ?? "argument"
                    throw failure(
                        .unsupportedMember,
                        at: position(of: blocking.syntax),
                        item: "\(place)\(spelling(of: blocking)) of \(callee), which an overload the engine does not support yet could take",
                        alternative: "leave it out or write the call another way"
                    )
                }
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "\(callee) with these arguments, which an overload the engine does not support could also take",
                    alternative: "pass different arguments, or write the call another way"
                )
            }
            return
        }
        let argument = values[first.index]
        let place = argument.isTrailing ? "trailing closure" : argument.label.map { "argument \($0):" } ?? "argument \(first.index + 1)"
        let argumentAt = position(of: argument.syntax)
        let candidatesForArgument = failures.filter { isSupported($0.parameter.kind) }
        guard let supported = candidatesForArgument.max(by: { affinity($0.parameter, argument.value) < affinity($1.parameter, argument.value) })?.parameter else {
            throw failure(
                .unsupportedMember,
                at: argumentAt,
                item: "\(place)\(spelling(of: argument)) of \(callee), whose type the engine does not support yet"
            )
        }
        let reported = diagnostics.count
        var detail: String?
        do {
            _ = try viewArgument(argument, parameter: supported, at: argumentAt)
        } catch {
            guard diagnostics.count == reported + 1, let last = diagnostics.last, last.code == .typeMismatch else { throw error }
            diagnostics.removeLast()
            detail = last.item
        }
        let reason = detail.map { "no overload of \(callee) the engine supports takes it: \($0)" } ?? "no overload of \(callee) the engine supports takes it"
        throw failure(.unsupportedMember, at: argumentAt, item: "\(place)\(spelling(of: argument)) of \(callee)", alternative: reason)
    }

    private func unknownStyle(_ candidates: [ViewAPI], _ values: [ViewCallArgument]) -> (code: DiagnosticCode, position: Int32, item: String, alternative: String)? {
        let styles = candidates.compactMap { api in api.parameters.first { $0.kind == .styleValue }?.valueType }
        guard let style = styles.first, styles.count == candidates.count, let names = swiftUIValues[style],
              values.count == 1, let argument = values.first, argument.label == nil, !argument.isTrailing else {
            return nil
        }
        if case .valueMember(nil, let name) = argument.value, names.contains(unbackticked(name)) {
            return nil
        }
        let choices = names.filter { isValue($0, of: style, on: platform) }.map { ".\($0)" }.joined(separator: ", ")
        return (.unsupportedMember, position(of: argument.syntax), "style \(text(of: argument.syntax))", "use one of \(choices)")
    }

    private func isValue(_ name: String, of type: String, on platform: TargetPlatform) -> Bool {
        guard let availability = swiftUIValueAvailability[type]?[name] else { return true }
        return availability.version(on: platform) != nil
    }

    func commonStyle(_ value: ViewCallValue, parameter: ViewAPIParameter, at: Int32) throws -> ViewCallValue {
        guard case .valueChoice = value else { return value }
        guard let unified = unifiedStyle(value, valueType: parameter.valueType) else {
            throw failure(.typeMismatch, at: at, item: "style branches of different types", alternative: "use styles of one type in every branch")
        }
        return unified
    }

    private func unifiedStyle(_ value: ViewCallValue, valueType: String?) -> ViewCallValue? {
        guard valueType == shapeStyleType || valueType == colorStyleType else { return value }
        var leaves: [(base: String?, name: String)] = []
        collectStyleLeaves(value, into: &leaves)
        guard leaves.allSatisfy({ $0.base == nil || $0.base == "Color" }) else { return nil }
        let hasQualifiedColor = leaves.contains { $0.base == "Color" }
        if valueType == colorStyleType {
            guard hasQualifiedColor else { return value }
            return leaves.allSatisfy({ isColorMember($0.name) }) ? asColors(value) : nil
        }
        let implicitTypes = leaves.map { $0.base == "Color" ? "Color" : swiftUIShapeStyleTypes[$0.name] }
        if let first = implicitTypes.first, let type = first, implicitTypes.allSatisfy({ $0 == type }) { return value }
        let common = hasQualifiedColor ? "Color" : implicitTypes.compactMap { $0 }.first
        guard common == "Color", leaves.allSatisfy({ isColorMember($0.name) }) else { return nil }
        return asColors(value)
    }

    private func isColorMember(_ name: String) -> Bool {
        swiftUIColorMembers.contains(name)
    }

    private func collectStyleLeaves(_ value: ViewCallValue, into leaves: inout [(base: String?, name: String)]) {
        switch value {
        case .valueMember(let base, let name):
            leaves.append((base, name))
        case .valueChoice(_, let first, let second):
            collectStyleLeaves(first, into: &leaves)
            collectStyleLeaves(second, into: &leaves)
        default:
            break
        }
    }

    private func scoreChoice(_ parameter: ViewAPIParameter, _ value: ViewCallValue) -> Int? {
        switch value {
        case .valueChoice(_, let first, let second):
            guard let left = scoreChoice(parameter, first), let right = scoreChoice(parameter, second) else { return nil }
            return min(left, right)
        default:
            return score(parameter, value)
        }
    }

    private func asColors(_ value: ViewCallValue) -> ViewCallValue {
        switch value {
        case .valueMember(_, let name):
            return .valueMember(base: "Color", name: name)
        case .valueChoice(let condition, let first, let second):
            return .valueChoice(condition: condition, asColors(first), asColors(second))
        default:
            return value
        }
    }
}

private var localizedKeyType: TypeRef { .swiftUIValue("LocalizedStringKey") }
var localizedResourceType: TypeRef { .swiftUIValue("LocalizedStringResource") }

private let unboundedParameterLabels: Set<String> = ["maxWidth", "maxHeight"]

private let swiftUIColorMembers: Set<String> = Set(
    (swiftUIValues[shapeStyleType] ?? []).filter { $0.hasPrefix("Color.") }.map { String($0.dropFirst("Color.".count)) }
)

let enabledIOSOnlyAPIs: Set<String> = [
    "View.interactiveDismissDisabled",
    "View.navigationBarBackButtonHidden",
    "View.navigationBarTitleDisplayMode",
    "View.presentationCornerRadius",
    "View.presentationDetents",
    "PresentationDetent.large",
    "PresentationDetent.medium",
    "View.presentationDragIndicator",
    "View.tabViewStyle",
    "NavigationBarItem.TitleDisplayMode.automatic",
    "NavigationBarItem.TitleDisplayMode.inline",
    "NavigationBarItem.TitleDisplayMode.large",
    "TabViewStyle.page",
    "View.textInputAutocapitalization",
    "TextInputAutocapitalization.characters",
    "TextInputAutocapitalization.never",
    "TextInputAutocapitalization.sentences",
    "TextInputAutocapitalization.words",
    "ListStyle.grouped",
    "ListStyle.insetGrouped",
    "PickerStyle.navigationLink",
    "PickerStyle.wheel",
    "View.listRowSpacing",
    "View.listSectionSpacing",
    "ListSectionSpacing.compact",
    "ListSectionSpacing.default",
    "EditButton.init",
    "EditButton",
    "ContentUnavailableView",
    "ContentUnavailableView.init",
]

let leftOutOnMacOSThoughMacOSHasIt: Set<String> = [
    "ContentUnavailableView",
    "interactiveDismissDisabled",
    "navigationBarBackButtonHidden",
    "presentationCornerRadius",
    "presentationDetents",
    "presentationDragIndicator",
    "tabViewStyle",
    "textContentType",
]

private let modifiersTakingValuesOf: [String: String] = [
    "TabViewStyle": "tabViewStyle",
    "PresentationDetent": "presentationDetents",
]
