import EngineDiagnostics
import EngineIR
import SwiftSyntax

let keyPathAlternative = "pass the key path straight to a function that takes a closure, such as map or filter, or write a closure such as { $0.name }"

extension Resolver {
    func keyPathOutsideAFunction(_ node: KeyPathExprSyntax) -> ResolveAbort {
        failure(.unsupportedSyntax, at: position(of: node), item: "key path \(text(of: node)) used as a value", alternative: keyPathAlternative)
    }

    func keyPathFunction(_ node: KeyPathExprSyntax, expected: TypeRef) throws -> Expr? {
        guard case .function(let parameters, let result) = solver.shallow(expected), parameters.count == 1 else { return nil }
        let at = position(of: node)
        let parameterType = parameters[0]
        if let root = node.root {
            let rootType = try resolveType(root)
            guard solver.unify(rootType, parameterType) else {
                throw failure(.typeMismatch, at: at, item: "key path \(text(of: node)) starts from \(solver.describe(rootType)), expected \(solver.describe(parameterType))")
            }
        }
        let names = try keyPathNames(node, owner: "key path")
        if case .variable = solver.shallow(parameterType), names.contains(where: { $0 != "self" }) {
            if solver.isPoisoned(parameterType) { throw ResolveAbort() }
            throw failure(.ambiguous, at: at, item: "cannot infer the root of key path \(text(of: node))", alternative: "write a closure such as { $0.name }")
        }
        let function = FunctionDecl(name: "closure", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        let parameter = Variable(name: "$0", isMutable: false, type: parameterType, owner: function)
        function.parameters = [Parameter(label: nil, variable: parameter, defaultValue: nil)]
        function.result = result
        let outerFunction = currentFunction
        currentFunction = function
        defer { currentFunction = outerFunction }
        let value = try keyPathValue(names, from: Expr(.variable(parameter), type: parameterType, position: at), at: at)
        guard solver.unify(value.type, result) else {
            if solver.isPoisoned(value.type) || solver.isPoisoned(result) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "key path \(text(of: node)) gives \(solver.describe(value.type)), expected \(solver.describe(result))")
        }
        function.body = [.returnValue(value, position: at)]
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    func keyPathNames(_ node: KeyPathExprSyntax, owner: String) throws -> [String] {
        let at = position(of: node)
        var names: [String] = []
        for component in node.components {
            guard case .property(let property) = component.component else {
                throw failure(
                    .unsupportedSyntax,
                    at: position(of: component),
                    item: "\(owner) component \(text(of: component))",
                    alternative: "use a key path of plain properties, such as \\.owner.name, or write a closure"
                )
            }
            guard property.declName.argumentNames == nil, property.genericArgumentClause == nil, component.period != nil || names.isEmpty else {
                throw failure(.unsupportedSyntax, at: position(of: component), item: "\(owner) component \(text(of: component))")
            }
            names.append(unbackticked(property.declName.baseName.text))
        }
        guard !names.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) \(text(of: node))", alternative: "name a property, as in \\.name")
        }
        return names
    }

    func keyPathValue(_ names: [String], from base: Expr, at: Int32) throws -> Expr {
        var value = base
        for name in names where name != "self" {
            value = try valueMember(name, base: value, at: at)
        }
        return value
    }
}
