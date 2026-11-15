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
            let value = try expression(base)
            guard solver.shallow(value.type) == .swiftUIValue("Color") else { throw ResolveAbort() }
            return value
        }
    }

    func isStyleRooted(_ syntax: ExprSyntax) -> Bool {
        if isColorGradient(syntax) { return true }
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
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base, member.declName.baseName.text == "gradient" {
            let color = try coerce(try expression(base), to: .swiftUIValue("Color"), syntax: base)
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

private let styleFunctionOwners: [String: String] = Dictionary(
    swiftUIEntries.filter { $0.isStaticMember && $0.valueType == $0.owner && swiftUIStyleTypes.contains($0.owner) }.map { ($0.name, $0.owner) },
    uniquingKeysWith: { first, _ in first }
)
