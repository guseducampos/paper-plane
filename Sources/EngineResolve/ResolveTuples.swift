import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let tupleAlternative = "label every element, as in (name: String, total: Double), or declare a struct"

extension Resolver {
    func labeledTupleType(_ node: TupleTypeSyntax) throws -> TypeRef {
        var fields: [(String, TypeRef)] = []
        for element in node.elements {
            guard let label = element.firstName, label.tokenKind != .wildcard, element.secondName == nil,
                  element.ellipsis == nil, element.inoutKeyword == nil else {
                throw failure(.unsupportedType, at: position(of: node), item: "tuple type \(text(of: node))", alternative: tupleAlternative)
            }
            fields.append((label.text, try resolveType(element.type)))
        }
        if fields.count == 2, fields[0].0 == "key", fields[1].0 == "value" {
            return .structure(keyValuePair(key: fields[0].1, value: fields[1].1))
        }
        return .structure(labeledTupleStructure(fields))
    }

    func labeledTuple(_ node: TupleExprSyntax, expected: TypeRef?, at: Int32) throws -> Expr {
        let elements = Array(node.elements)
        if let expected, case .structure(let structure) = solver.shallow(expected),
           tupleStructureIDs.contains(ObjectIdentifier(structure)) || pairStructureIDs.contains(ObjectIdentifier(structure)),
           structure.fields.count == elements.count {
            var values: [Expr] = []
            for (element, field) in zip(elements, structure.fields) {
                if let label = element.label, label.text != field.name {
                    throw failure(.typeMismatch, at: position(of: element), item: "tuple element \(label.text) where \(field.name) is expected", alternative: "write the labels of \(structure.name)")
                }
                values.append(try coerce(try expression(element.expression, expected: field.type), to: field.type, syntax: element.expression))
            }
            return Expr(.structInit(structure, values), type: expected, position: at)
        }
        var fields: [(String, TypeRef)] = []
        var values: [Expr] = []
        for element in elements {
            guard let label = element.label, label.tokenKind != .wildcard else {
                throw failure(.unsupportedType, at: at, item: "tuple expression \(text(of: node))", alternative: tupleAlternative)
            }
            let value = try expression(element.expression)
            settleLiteralBase(value)
            if solver.isUnresolved(value.type) {
                throw failure(.ambiguous, at: position(of: element), item: "cannot infer the type of tuple element \(label.text)")
            }
            fields.append((label.text, value.type))
            values.append(value)
        }
        guard Set(fields.map(\.0)).count == fields.count else {
            throw failure(.typeMismatch, at: at, item: "tuple expression \(text(of: node)) with a repeated label")
        }
        let structure = labeledTupleStructure(fields)
        return Expr(.structInit(structure, values), type: .structure(structure), position: at)
    }

    private func labeledTupleStructure(_ fields: [(String, TypeRef)]) -> StructDecl {
        let name = "(" + fields.map { "\($0.0): \(solver.describe($0.1))" }.joined(separator: ", ") + ")"
        return tupleResult(named: name, fields: fields)
    }
}
