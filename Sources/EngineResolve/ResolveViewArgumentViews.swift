import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func isViewArgumentShape(_ syntax: ExprSyntax) -> Bool {
        if isViewHelperReference(syntax) { return true }
        guard syntax.is(FunctionCallExprSyntax.self), case .named(let name)? = valueRoot(of: syntax) else { return false }
        if lookup(name) == nil, visibleGlobalFunctions(name) == nil, let structure = structNamed(name) {
            return viewStructs[ObjectIdentifier(structure)] != nil || isShapeStruct(structure)
        }
        return (swiftUIViewNames.contains(name) || isCapabilityViewName(name)) && isUnshadowedTypeName(name)
    }

    func viewArgumentScore(_ value: ViewCallValue) -> Int? {
        switch value {
        case .viewExpression(let syntax), .shapeExpression(let syntax), .valueExpression(let syntax):
            return probeViewArgument(syntax) ? 2 : nil
        case .valueMember(let base?, let name) where base == "Color":
            return swiftUIValueIndices["Color"]?[name] != nil ? 1 : nil
        case .resolved(let value):
            let type = solver.shallow(value.type)
            return type == .swiftUIValue("Color") || type == .swiftUIValue(textValueType) ? 1 : nil
        default:
            return nil
        }
    }

    func viewValueArgument(_ argument: ViewCallArgument, at: Int32) throws -> Expr {
        if case .resolved(let value) = argument.value {
            if solver.shallow(value.type) == .swiftUIValue(textValueType) {
                return Expr(value.kind, type: .view, position: value.position)
            }
            return Expr(.view(api: colorViewNodeAPI, arguments: [value]), type: .view, position: at)
        }
        return try viewExpression(argument.syntax).expression
    }

    private func probeViewArgument(_ syntax: ExprSyntax) -> Bool {
        let key = ValueProbeKey(id: syntax.id, type: "View", root: .any)
        if let known = valueProbeResults[key] { return known }
        let helperCount = helpersInsideButtons.count
        defer { helpersInsideButtons.removeSubrange(min(helperCount, helpersInsideButtons.count)...) }
        let result = probes { try viewExpression(syntax).expression }
        valueProbeResults[key] = result
        return result
    }
}

private let colorViewNodeAPI = -9
