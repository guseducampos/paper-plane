import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func takesStyleValues(_ parameter: ViewAPIParameter) -> Bool {
        parameter.valueType == shapeStyleType
    }

    func isColorGradient(_ syntax: ExprSyntax) -> Bool {
        guard importsSwiftUI, let member = syntax.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "gradient",
              member.declName.argumentNames == nil, let base = member.base else {
            return false
        }
        return probes {
            let value = try gradientColor(base)
            guard solver.shallow(value.type) == .swiftUIValue("Color") else { throw ResolveAbort() }
            return value
        }
    }

    private func gradientColor(_ base: ExprSyntax) throws -> Expr {
        guard let implicit = base.as(MemberAccessExprSyntax.self), implicit.base == nil else {
            return try expression(base)
        }
        let name = implicit.declName.baseName.text
        guard implicit.declName.argumentNames == nil, swiftUIShapeStyleTypes[name] == "Color" else {
            throw failure(.unsupportedMember, at: position(of: base), item: "style .\(name).gradient", alternative: "write Color.\(name).gradient with a color")
        }
        return try expression(base, expected: .swiftUIValue("Color"))
    }

    func isHierarchicalStyle(_ syntax: ExprSyntax) -> Bool {
        hierarchicalStyleRoot(syntax) != nil || styleOpacityParts(syntax) != nil
    }

    private func styleOpacityParts(_ syntax: ExprSyntax) -> (base: ExprSyntax, amount: ExprSyntax)? {
        guard importsSwiftUI, let call = syntax.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "opacity", member.declName.argumentNames == nil, let base = member.base,
              call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else { return nil }
        if hierarchicalStyleRoot(base) != nil { return (base, argument.expression) }
        guard let root = base.as(MemberAccessExprSyntax.self), root.base == nil, root.declName.argumentNames == nil,
              let type = swiftUIShapeStyleTypes[root.declName.baseName.text], type != "Color" else { return nil }
        return (base, argument.expression)
    }

    private func hierarchicalStyleRoot(_ syntax: ExprSyntax) -> (root: MemberAccessExprSyntax, level: Int)? {
        guard importsSwiftUI, let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              let level = hierarchicalLevels.firstIndex(of: member.declName.baseName.text),
              let root = member.base?.as(MemberAccessExprSyntax.self), root.base == nil, root.declName.argumentNames == nil,
              let type = swiftUIShapeStyleTypes[root.declName.baseName.text], type != "HierarchicalShapeStyle" else {
            return nil
        }
        return (root, level + 1)
    }

    private func rejectForegroundLevel(_ root: MemberAccessExprSyntax, at: Int32) throws {
        guard root.declName.baseName.text == "foreground" else { return }
        throw failure(
            .unsupportedMember,
            at: at,
            item: "a level of .foreground such as .foreground.secondary, which crashes SwiftUI when an image draws it under another foreground style",
            alternative: "write .secondary, .tertiary, .quaternary or .quinary"
        )
    }

    func isStyleRooted(_ syntax: ExprSyntax) -> Bool {
        if isColorGradient(syntax) || isHierarchicalStyle(syntax) { return true }
        switch valueRoot(of: syntax) {
        case .implicit(let name)?: return styleFunctionOwners[name] != nil
        case .named(let name)?: return swiftUIStyleTypes.contains(name) && isUnshadowedTypeName(name)
        case nil: return false
        }
    }

    func probeStyleExpression(_ syntax: ExprSyntax) -> Bool {
        let key = ValueProbeKey(id: syntax.id, type: "ShapeStyle", root: .any)
        if let known = valueProbeResults[key] { return known }
        let result = probes { try styleExpressionNode(syntax) }
        valueProbeResults[key] = result
        return result
    }

    func styleExpressionNode(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        if let parts = styleOpacityParts(syntax) {
            let root = hierarchicalStyleRoot(parts.base) != nil
                ? try styleExpressionNode(parts.base)
                : try valueExpressionNode(parts.base, type: shapeStyleType, root: .any)
            if let member = parts.base.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "foreground" {
                try rejectForegroundLevel(member, at: at)
            }
            let amount = try coerce(try expression(parts.amount, expected: .double), to: .double, syntax: parts.amount)
            return Expr(.view(api: styleOpacityAPI, arguments: [root, amount]), type: .view, position: at)
        }
        if let hierarchical = hierarchicalStyleRoot(syntax) {
            try rejectForegroundLevel(hierarchical.root, at: at)
            let root = try valueExpressionNode(ExprSyntax(hierarchical.root), type: shapeStyleType, root: .any)
            let level = Expr(.integerLiteral(hierarchical.level, Double(hierarchical.level)), type: .int, position: at)
            return Expr(.view(api: hierarchicalStyleAPI, arguments: [root, level]), type: .view, position: at)
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base, member.declName.baseName.text == "gradient" {
            let color = try coerce(try gradientColor(base), to: .swiftUIValue("Color"), syntax: base)
            return Expr(.view(api: colorGradientAPI, arguments: [color]), type: .view, position: at)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedMember, at: at, item: "style \(text(of: syntax))")
        }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            let name = reference.baseName.text
            guard swiftUIStyleTypes.contains(name), isUnshadowedTypeName(name) else {
                throw failure(.unsupportedMember, at: at, item: "style \(text(of: syntax))")
            }
            if swiftUIViewNames.contains(name) {
                return try viewExpression(syntax).expression
            }
            return try valueExpressionNode(syntax, type: name, root: .any)
        }
        guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.declName.argumentNames == nil else {
            throw failure(.unsupportedMember, at: at, item: "style \(text(of: syntax))")
        }
        let name = callee.declName.baseName.text
        if let base = callee.base {
            guard let owner = base.as(DeclReferenceExprSyntax.self)?.baseName.text, swiftUIStyleTypes.contains(owner), isUnshadowedTypeName(owner) else {
                throw failure(.unsupportedMember, at: at, item: "style \(text(of: syntax))")
            }
            return try valueExpressionNode(syntax, type: owner, root: .any)
        }
        guard let owner = styleFunctionOwners[name] else {
            throw failure(.unsupportedMember, at: at, item: "style .\(name)")
        }
        return try valueExpressionNode(syntax, type: owner, root: .any)
    }
}

private let colorGradientAPI = -13
let hierarchicalStyleAPI = -51
let styleOpacityAPI = -57
private let hierarchicalLevels = ["secondary", "tertiary", "quaternary", "quinary"]

private let styleFunctionOwners: [String: String] = Dictionary(
    swiftUIEntries.filter { $0.isStaticMember && $0.valueType == $0.owner && swiftUIStyleTypes.contains($0.owner) }.map { ($0.name, $0.owner) },
    uniquingKeysWith: { first, _ in first }
)
