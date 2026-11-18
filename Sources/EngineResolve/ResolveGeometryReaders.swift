import EngineDiagnostics
import EngineIR
import SwiftSyntax

let geometryReaderViewAPI = -66
private let geometryReaderAlternative = "write GeometryReader { proxy in ... } and read proxy.size or proxy.frame(in: .local)"

extension Resolver {
    func geometryReader(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let content = try geometryReaderContent(call, at: at)
        let parameter = try geometryReaderParameter(content, at: at)
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let slot = { (index: Int) in
            Expr(.stateSlot(index: index, defaultValue: Expr(.floatLiteral(0), type: .double, position: at)), type: .stateBox(.double), position: at)
        }
        let dimension = { (index: Int) in Expr(.stateValue(slot(index)), type: .double, position: at) }
        let size = Expr(.structInit(geometry.size, [dimension(0), dimension(1)]), type: sizeType, position: at)
        let proxyValue = Expr(.structInit(geometry.proxy, [size]), type: proxyType, position: at)
        return try withScope {
            let proxy = Variable(name: parameter ?? "_", isMutable: false, type: proxyType, owner: currentFunction)
            if let parameter {
                scope.variables[parameter] = proxy
            }
            let children = try viewBuilderChildren(content.statements)
            let built = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
            let measuredSlot = {
                Expr(.stateSlot(index: 2, defaultValue: Expr(.boolLiteral(false), type: .bool, position: at)), type: .stateBox(.bool), position: at)
            }
            let measured = Expr(.stateValue(measuredSlot()), type: .bool, position: at)
            let reader = { (shown: [Expr]) in
                Expr(.view(api: geometryReaderViewAPI, arguments: [slot(0), slot(1), measuredSlot(), self.childrenList(shown, at: at)]), type: .view, position: at)
            }
            let builtTarget = Expr(.variable(built), type: .view, position: at)
            let inScope: [Stmt] = [
                .declare(proxy, proxyValue),
                .ifElse(
                    [.boolean(measured)],
                    then: [.assign(target: builtTarget, value: reader(children), position: at)],
                    otherwise: [.assign(target: builtTarget, value: reader([]), position: at)]
                ),
            ]
            nextViewSite += 1
            return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        }
    }

    private func geometryReaderContent(_ call: FunctionCallExprSyntax, at: Int32) throws -> ClosureExprSyntax {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of GeometryReader", alternative: geometryReaderAlternative)
        }
        if let trailing = call.trailingClosure, call.arguments.isEmpty {
            return trailing
        }
        if call.trailingClosure == nil, call.arguments.count == 1, let only = call.arguments.first, only.label?.text == "content",
           let closure = only.expression.as(ClosureExprSyntax.self) {
            return closure
        }
        throw failure(.unsupportedSyntax, at: at, item: "GeometryReader arguments", alternative: geometryReaderAlternative)
    }

    private func geometryReaderParameter(_ content: ClosureExprSyntax, at: Int32) throws -> String? {
        guard let signature = content.signature else {
            throw failure(.unsupportedSyntax, at: at, item: "GeometryReader content without a named parameter", alternative: geometryReaderAlternative)
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, let name = names.first else {
            throw failure(.unsupportedSyntax, at: position(of: signature), item: "GeometryReader content signature \(text(of: signature))", alternative: geometryReaderAlternative)
        }
        switch name.name.tokenKind {
        case .identifier(let text): return text
        case .wildcard: return nil
        default: throw failure(.unsupportedSyntax, at: position(of: name), item: "GeometryReader parameter \(text(of: name))", alternative: geometryReaderAlternative)
        }
    }

    func rejectGeometryProxyConstruction(_ name: String, at: Int32) throws {
        guard name == geometryProxyTypeName, isUnshadowedGeometryName(name) else { return }
        throw failure(.unsupportedSyntax, at: at, item: "GeometryProxy built by the program", alternative: "read the proxy that GeometryReader passes to its content")
    }
}
