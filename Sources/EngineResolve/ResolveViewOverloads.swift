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
        api.introduced.map { $0 <= system } ?? true
    }

    func requireAvailable(_ api: ViewAPI, at: Int32) throws {
        guard let introduced = api.introduced, introduced > system else { return }
        let name = api.name == "init" ? api.owner : "\(api.owner).\(api.name)"
        throw unavailable(name, since: introduced, at: at)
    }

    func requireAvailableValue(_ name: String, base: String? = nil, of type: String?, at: Int32) throws {
        guard let type else { return }
        let key = base == "Color" && (type == shapeStyleType || type == colorStyleType) ? "Color.\(name)" : name
        guard let introduced = swiftUIValueAvailability[type]?[key], introduced > system else { return }
        throw unavailable(".\(name)", since: introduced, at: at)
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
        case (.colorArray, .arrayLiteral(let syntax)):
            return probes({ try self.expression(syntax, expected: .array(.swiftUIValue("Color"))) }) ? 2 : nil
        case (.colorArray, .resolved(let value)):
            guard case .array(let element) = solver.shallow(value.type) else { return nil }
            return solver.shallow(element) == .swiftUIValue("Color") ? 2 : nil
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
            throw failure(.unsupportedMember, at: at, item: item)
        }
        return api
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
        let choices = names.map { ".\($0)" }.joined(separator: ", ")
        return (.unsupportedMember, position(of: argument.syntax), "style \(text(of: argument.syntax))", "use one of \(choices)")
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
