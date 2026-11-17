import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func isColorViewValue(_ syntax: ExprSyntax) -> Bool {
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "Color" {
            return isUnshadowedTypeName("Color")
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              let base = callee.base, !base.is(DeclReferenceExprSyntax.self), isUnshadowedTypeName("Color"),
              isValueExpressionShape(syntax) else {
            return false
        }
        let name = callee.declName.baseName.text
        guard importedAPIs("Color.\(name)").contains(where: { $0.hasReceiver }) else { return false }
        return probeValueExpression(syntax, parameter: ViewAPIParameter(label: nil, kind: .value, hasDefault: false, valueType: colorStyleType, group: nil))
    }

    func firstClassValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        if importsSwiftUI, let array = syntax.as(ArrayExprSyntax.self), let expected, case .swiftUIValue(let type) = solver.shallow(expected),
           swiftUIOptionSetTypes.contains(type) {
            return try optionSetNode(array, type: type)
        }
        guard importsSwiftUI, let type = firstClassValueType(of: syntax, expected: expected) else { return nil }
        return firstClassValue(try valueExpressionNode(syntax, type: type, root: .any), type: type)
    }

    func textValue(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, viewArgumentContext == nil, syntax.is(FunctionCallExprSyntax.self), case .named(let name)? = valueRoot(of: syntax),
              name == textValueType, isUnshadowedTypeName(name) else {
            return nil
        }
        let resolved = try viewExpression(syntax)
        guard resolved.concreteType == textValueType else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(text(of: syntax)) is a view, not Text", alternative: "use only Text's own modifiers, such as bold() or foregroundStyle(_:)")
        }
        return Expr(resolved.expression.kind, type: .swiftUIValue(textValueType), position: resolved.expression.position)
    }

    func firstClassValueMethod(_ member: MemberAccessExprSyntax, receiver: Expr, type: String) throws -> Expr {
        guard viewDepth + methodChainLength(member) <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: position(of: member), item: "view expression is nested too deeply")
        }
        let name = member.declName.baseName.text
        let item = "\(type).\(name) arguments"
        guard let call = member.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == ExprSyntax(member).id else {
            throw failure(.unsupportedMember, at: position(of: member), item: "\(type).\(name)")
        }
        let candidates = type == textValueType
            ? importedAPIs("Text.\(name)").filter { $0.isText && $0.name != "init" }
            : importedAPIs("\(type).\(name)").filter { $0.valueType == type && $0.hasReceiver }
        guard !candidates.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: member), item: "\(type).\(name)")
        }
        return firstClassValue(try valueCall(call, candidates, receiver: receiver, item: item), type: type)
    }

    private func firstClassValue(_ value: Expr, type: String) -> Expr {
        if case .integerLiteral(let index, _) = value.kind {
            let arguments = isExactComponentColor(index ?? -1, type: type) ? [value, Expr(.boolLiteral(true), type: .bool, position: value.position)] : [value]
            return Expr(.view(api: staticValueAPI, arguments: arguments), type: .swiftUIValue(type), position: value.position)
        }
        return Expr(value.kind, type: .swiftUIValue(type), position: value.position)
    }

    private func isExactComponentColor(_ index: Int, type: String) -> Bool {
        guard type == "Color", let names = swiftUIValues[type], names.indices.contains(index) else { return false }
        return exactComponentColorNames.contains(names[index])
    }

    private func firstClassValueType(of syntax: ExprSyntax, expected: TypeRef?) -> String? {
        switch valueRoot(of: syntax) {
        case .implicit(let name)?:
            if isOptionalCaseName(name), case .optional? = expected.map({ solver.shallow($0) }) { return nil }
            var type = expected.map { solver.shallow($0) }
            while case .optional(let wrapped)? = type {
                type = solver.shallow(wrapped)
            }
            guard case .swiftUIValue(let name)? = type else { return nil }
            return name
        case .named(let name)?:
            guard firstClassValueRoots.contains(name), isUnshadowedTypeName(name) else { return nil }
            return qualifiedValueTypeName(of: syntax)
        case nil:
            return nil
        }
    }

    func qualifiedValueTypeName(of syntax: ExprSyntax) -> String? {
        var names: [String] = []
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                current = call.calledExpression
            } else if let member = current.as(MemberAccessExprSyntax.self), let base = member.base {
                names.append(member.declName.baseName.text)
                current = base
            } else if let reference = current.as(DeclReferenceExprSyntax.self) {
                names.append(reference.baseName.text)
                break
            } else {
                return nil
            }
        }
        let path = Array(names.reversed())
        for length in stride(from: path.count, through: 1, by: -1) {
            let name = path.prefix(length).joined(separator: ".")
            if firstClassValueTypes.contains(name) { return name }
        }
        return nil
    }

    func optionSetNode(_ array: ArrayExprSyntax, type: String) throws -> Expr {
        let at = position(of: array)
        let members = try array.elements.map { element in
            try coerce(try expression(element.expression, expected: .swiftUIValue(type)), to: .swiftUIValue(type), syntax: element.expression)
        }
        let list = Expr(.arrayLiteral(members), type: .array(.swiftUIValue(type)), position: at)
        return Expr(.view(api: optionSetAPI, arguments: [list]), type: .swiftUIValue(type), position: at)
    }

    private func methodChainLength(_ member: MemberAccessExprSyntax) -> Int {
        var length = 1
        var current = member.base
        while let call = current?.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self) {
            length += 1
            current = callee.base
        }
        return length
    }

    private func isProgramValueCall(_ syntax: ExprSyntax) -> Bool {
        guard case .named(let name)? = valueRoot(of: syntax) else { return false }
        if let structure = structNamed(name), lookup(name) == nil { return viewStructs[ObjectIdentifier(structure)] == nil }
        return lookup(name) != nil || globalFunctions[name] != nil
    }

    private func isColorMethodCall(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              callee.base != nil else {
            return false
        }
        return importedAPIs("Color.\(callee.declName.baseName.text)").contains { $0.valueType == "Color" && $0.hasReceiver }
    }

    func valueRoot(of syntax: ExprSyntax) -> ValueRoot? {
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                current = call.calledExpression
            } else if let member = current.as(MemberAccessExprSyntax.self) {
                guard let base = member.base else { return .implicit(member.declName.baseName.text) }
                current = base
            } else if let reference = current.as(DeclReferenceExprSyntax.self) {
                return .named(reference.baseName.text)
            } else {
                return nil
            }
        }
    }

    func textValueView(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, !syntax.is(FunctionCallExprSyntax.self) || !(valueRoot(of: syntax).map { root in
            if case .named(let name) = root, lookup(name) == nil {
                if let structure = structNamed(name) {
                    let table = members[ObjectIdentifier(structure)]
                    return viewStructs[ObjectIdentifier(structure)] != nil && table?.staticProperties.isEmpty != false && table?.staticMethods.isEmpty != false
                }
                return globalFunctions[name] == nil && enumNamed(name) == nil
            }
            if case .named = root { return false }
            return true
        } ?? true) else {
            return nil
        }
        let isText = probes {
            let value = try expression(syntax)
            guard solver.shallow(value.type) == .swiftUIValue(textValueType) else { throw ResolveAbort() }
            return value
        }
        return isText ? try expression(syntax) : nil
    }

    func isColorValueView(_ syntax: ExprSyntax) -> Bool {
        guard importsSwiftUI, !syntax.is(FunctionCallExprSyntax.self) || isColorMethodCall(syntax) || isProgramValueCall(syntax) else {
            return false
        }
        return probes {
            let value = try expression(syntax)
            guard solver.shallow(value.type) == .swiftUIValue("Color") else { throw ResolveAbort() }
            return value
        }
    }

    func isUnshadowedValueType(_ name: String) -> Bool {
        isUnshadowedTypeName(name.split(separator: ".").first.map(String.init) ?? name)
    }

    func isUnshadowedTypeName(_ name: String) -> Bool {
        lookup(name) == nil && structNamed(name) == nil && enumNamed(name) == nil && globalFunctions[name] == nil
    }

    func isValueExpressionShape(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else {
            return false
        }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return isComputedValueTypeName(reference.baseName.text)
        }
        guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self) else { return false }
        guard let base = callee.base else { return true }
        if let reference = base.as(DeclReferenceExprSyntax.self) {
            return isComputedValueTypeName(reference.baseName.text)
        }
        if let member = base.as(MemberAccessExprSyntax.self) {
            guard let root = member.base else { return true }
            return root.as(DeclReferenceExprSyntax.self).map { isComputedValueTypeName($0.baseName.text) } == true
        }
        return isValueExpressionShape(base)
    }

    func accepts(_ valueType: String?, _ type: String) -> Bool {
        valueType == type || (type == "Color" && isShapeStyle(valueType))
    }

    private func isComputedValueTypeName(_ name: String) -> Bool {
        computedValueTypes.contains(name) && isUnshadowedTypeName(name)
    }

    func computedValueRule(_ parameter: ViewAPIParameter) -> (type: String, root: ComputedRoot)? {
        guard let valueType = parameter.valueType else { return nil }
        if computedValueTypes.contains(valueType) { return (valueType, .any) }
        switch valueType {
        case shapeStyleType, shapeStyleColorType: return ("Color", .colorStyle)
        case colorStyleType: return ("Color", .qualified)
        default: return nil
        }
    }

    func probeValueExpression(_ syntax: ExprSyntax, parameter: ViewAPIParameter) -> Bool {
        guard let rule = computedValueRule(parameter) else { return false }
        let key = ValueProbeKey(id: syntax.id, type: rule.type, root: rule.root)
        if let known = valueProbeResults[key] { return known }
        let result = runValueProbe(syntax, rule: rule)
        valueProbeResults[key] = result
        return result
    }

    private func runValueProbe(_ syntax: ExprSyntax, rule: (type: String, root: ComputedRoot)) -> Bool {
        probes { try valueExpressionNode(syntax, type: rule.type, root: rule.root) }
    }

    func probes(_ body: () throws -> Expr) -> Bool {
        let solverMark = solver.mark()
        let diagnosticCount = diagnostics.count
        let checkCount = deferredChecks.count
        let functionCount = allFunctions.count
        let captures = currentFunction.captures
        let wasProbing = isProbingValues
        isProbingValues = true
        defer {
            solver.rollback(to: solverMark)
            diagnostics.removeSubrange(diagnosticCount...)
            deferredChecks.removeSubrange(min(checkCount, deferredChecks.count)...)
            allFunctions.removeSubrange(functionCount...)
            currentFunction.captures = captures
            isProbingValues = wasProbing
        }
        return (try? body()) != nil
    }

    func valueExpressionNode(_ syntax: ExprSyntax, type: String, root: ComputedRoot) throws -> Expr {
        let at = position(of: syntax)
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil {
            let name = member.declName.baseName.text
            if let base = member.base {
                guard text(of: base) == type, isUnshadowedValueType(type) else {
                    throw failure(.unsupportedMember, at: at, item: "value \(text(of: member))")
                }
            } else {
                guard root.allowsImplicit(name) else {
                    throw failure(.unsupportedMember, at: at, item: "value .\(name) here", alternative: "write \(type).\(name)")
                }
            }
            guard let index = swiftUIValues[type]?.firstIndex(of: name) else {
                throw failure(.unsupportedMember, at: at, item: "value \(type).\(name)")
            }
            try requireAvailableValue(name, of: type, at: at)
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedMember, at: at, item: "value \(text(of: syntax))")
        }
        if text(of: call.calledExpression) == type, isUnshadowedValueType(type) {
            let candidates = importedAPIs("\(type).init").filter { $0.valueType == type }
            return try valueCall(call, candidates, receiver: nil, item: "\(type) arguments")
        }
        guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.declName.argumentNames == nil else {
            throw failure(.unsupportedMember, at: at, item: "value \(text(of: syntax))")
        }
        let name = callee.declName.baseName.text
        let item = "\(type).\(name) arguments"
        if let base = callee.base, !(text(of: base) == type && isUnshadowedValueType(type)) {
            let receiver = try valueExpressionNode(base, type: type, root: root)
            let candidates = importedAPIs("\(type).\(name)").filter { $0.valueType == type && $0.hasReceiver }
            return try valueCall(call, candidates, receiver: receiver, item: item)
        }
        if callee.base == nil, root != .any {
            throw failure(.unsupportedMember, at: at, item: "value .\(name) here", alternative: "write \(type).\(name)")
        }
        let candidates = importedAPIs("\(type).\(name)").filter { $0.valueType == type && !$0.hasReceiver }
        return try valueCall(call, candidates, receiver: nil, item: item)
    }

    private func valueCall(_ call: FunctionCallExprSyntax, _ candidates: [ViewAPI], receiver: Expr?, item: String) throws -> Expr {
        let at = position(of: call)
        let member = item.hasSuffix(" arguments") ? String(item.dropLast(" arguments".count)) : item
        if member == "Color", let system = try systemColor(call, at: at) {
            return system
        }
        if candidates.isEmpty, let alternative = swiftUIExcludedValueMembers[member] {
            throw failure(.unsupportedMember, at: at, item: "value \(member), which the engine leaves out on purpose", alternative: alternative)
        }
        guard !candidates.isEmpty else {
            throw failure(.unsupportedMember, at: at, item: item)
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: item, at: at)
        return try view(api, receiver: receiver, values, at: at)
    }
}

let systemColorNames = [
    "systemBackground", "secondarySystemBackground", "tertiarySystemBackground",
    "systemGroupedBackground", "secondarySystemGroupedBackground", "tertiarySystemGroupedBackground",
    "label", "secondaryLabel", "tertiaryLabel", "quaternaryLabel",
    "systemFill", "secondarySystemFill", "tertiarySystemFill", "quaternarySystemFill",
    "placeholderText", "separator", "opaqueSeparator", "link",
    "systemGray", "systemGray2", "systemGray3", "systemGray4", "systemGray5", "systemGray6",
    "systemRed", "systemOrange", "systemYellow", "systemGreen", "systemMint", "systemTeal",
    "systemCyan", "systemBlue", "systemIndigo", "systemPurple", "systemPink", "systemBrown",
    "black", "white", "gray", "darkGray", "lightGray", "red", "green", "blue", "orange", "yellow",
    "purple", "brown", "cyan", "magenta", "clear",
]
private let systemColorAPI = -44

extension Resolver {
    func systemColor(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard call.arguments.count == 1, call.trailingClosure == nil, let argument = call.arguments.first,
              argument.label == nil || argument.label?.text == "uiColor",
              let member = argument.expression.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base == nil || member.base.map({ text(of: $0) }) == "UIColor" else {
            return nil
        }
        let name = member.declName.baseName.text
        if argument.label == nil, member.base == nil, swiftUIValues["Color"]?.contains(name) == true { return nil }
        guard platform == .iOS else {
            throw unavailableOnPlatform("Color(\(text(of: argument)))", alternative: "use a SwiftUI color such as Color.secondary or Color.gray", at: at)
        }
        guard let index = systemColorNames.firstIndex(of: name) else {
            throw failure(
                .unsupportedMember,
                at: position(of: argument.expression),
                item: "UIKit color .\(name)",
                alternative: "use a system color such as .systemBackground, .secondarySystemBackground, .label or .systemGray6"
            )
        }
        return Expr(.view(api: systemColorAPI, arguments: [Expr(.integerLiteral(index, Double(index)), type: .int, position: at)]), type: .view, position: at)
    }
}

private let staticValueAPI = -11
private let exactComponentColorNames: Set<String> = ["white", "black", "clear"]
private let optionSetAPI = -14
let firstClassValueTypes = swiftUIFirstClassValueTypes
private let firstClassValueRoots = Set(firstClassValueTypes.map { $0.split(separator: ".").first.map(String.init) ?? $0 })
let localizedValueTypes: Set<String> = ["LocalizedStringKey", "LocalizedStringResource"]
let textValueType = "Text"

enum ValueRoot {
    case implicit(String)
    case named(String)
}

private func isOptionalCaseName(_ name: String) -> Bool {
    name == "none" || name == "some"
}
private let computedValueTypes = Set(swiftUIEntries.compactMap(\.valueType))

struct ValueProbeKey: Hashable {
    let id: SyntaxIdentifier
    let type: String
    let root: ComputedRoot
}

enum ComputedRoot: Hashable {
    case any
    case colorStyle
    case qualified

    func allowsImplicit(_ name: String) -> Bool {
        switch self {
        case .any: true
        case .colorStyle: swiftUIShapeStyleTypes[name] == "Color"
        case .qualified: false
        }
    }
}

let shapeStyleColorType = "ShapeStyleColor"
let shapeStyleType = "AnyShapeStyleValue"
let colorStyleType = "ColorStyleValue"

func isShapeStyle(_ valueType: String?) -> Bool {
    valueType == shapeStyleColorType || valueType == shapeStyleType || valueType == colorStyleType
}
