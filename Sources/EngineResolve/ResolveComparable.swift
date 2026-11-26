import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func isDeclaredComparable(_ type: TypeRef) -> Bool {
        guard !comparableDeclarations.isEmpty, let identity = nominalIdentity(solver.shallow(type)) else { return false }
        return comparableDeclarations[identity] != nil
    }

    func prepareOrderings() {
        guard !comparableDeclarations.isEmpty else { return }
        for structure in allStructs {
            guard let position = comparableDeclarations[ObjectIdentifier(structure)] else { continue }
            structure.ordering = ordering(of: .structure(structure), named: structure.name, at: position, synthesizes: false)
            orderingExtremes[ObjectIdentifier(structure)] = makeOrderingExtremes(of: .structure(structure), at: position)
        }
        for enumeration in allEnums {
            guard let position = comparableDeclarations[ObjectIdentifier(enumeration)] else { continue }
            let identity = ObjectIdentifier(enumeration)
            let isPlain = enumRawTypes[identity] == nil && !enumsWithUnreadRawType.contains(identity)
            if isPlain, enumeration.hasPayloads, customOperator("<", on: .enumeration(enumeration)) == nil {
                rejectSynthesizedPayloadOrdering(of: enumeration, at: position)
                continue
            }
            enumeration.ordering = ordering(of: .enumeration(enumeration), named: enumeration.name, at: position, synthesizes: isPlain && !enumeration.hasPayloads)
            orderingExtremes[identity] = makeOrderingExtremes(of: .enumeration(enumeration), at: position)
        }
    }

    private func ordering(of type: TypeRef, named name: String, at position: Int32, synthesizes: Bool) -> OrderingFunctions? {
        guard let less = customOperator("<", on: type) else {
            if !synthesizes {
                report(
                    .typeMismatch,
                    at: position,
                    item: "type '\(name)' does not conform to protocol 'Comparable'",
                    alternative: "declare static func < (lhs: \(name), rhs: \(name)) -> Bool"
                )
            }
            return nil
        }
        return OrderingFunctions(
            less: less,
            greater: orderingWrapper(">", less: less, type: type, swapsOperands: true, negates: false, at: position),
            lessOrEqual: orderingWrapper("<=", less: less, type: type, swapsOperands: true, negates: true, at: position),
            greaterOrEqual: orderingWrapper(">=", less: less, type: type, swapsOperands: false, negates: true, at: position)
        )
    }

    private func rejectSynthesizedPayloadOrdering(of enumeration: EnumDecl, at position: Int32) {
        let comparable = enumeration.cases.allSatisfy { $0.payload.allSatisfy { isComparablePayload($0.type) } }
        report(
            comparable ? .unsupportedSyntax : .typeMismatch,
            at: position,
            item: comparable
                ? "Comparable synthesized for the enum \(enumeration.name), whose cases have payloads"
                : "type '\(enumeration.name)' does not conform to protocol 'Comparable'",
            alternative: "declare static func < (lhs: \(enumeration.name), rhs: \(enumeration.name)) -> Bool"
        )
    }

    private func isComparablePayload(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .string, .character, .date: true
        case let other: isDeclaredComparable(other)
        }
    }

    private func orderingWrapper(_ name: String, less: FunctionDecl, type: TypeRef, swapsOperands: Bool, negates: Bool, at position: Int32) -> FunctionDecl {
        let function = FunctionDecl(name: name, position: position)
        let lhs = Variable(name: "lhs", isMutable: false, type: type, owner: function)
        let rhs = Variable(name: "rhs", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: lhs, defaultValue: nil), Parameter(label: nil, variable: rhs, defaultValue: nil)]
        function.result = .bool
        let first = Expr(.variable(swapsOperands ? rhs : lhs), type: type, position: position)
        let second = Expr(.variable(swapsOperands ? lhs : rhs), type: type, position: position)
        let call = Expr(.call(less, [first, second]), type: .bool, position: position)
        let result = negates ? Expr(.logicalNot(call), type: .bool, position: position) : call
        function.body = [.returnValue(result, position: position)]
        allFunctions.append(function)
        return function
    }

    func orderingExtremeCall(_ name: String, _ values: [Expr], type: TypeRef, at: Int32) throws -> Expr {
        guard values.count == 2, let identity = nominalIdentity(solver.shallow(type)), let extremes = orderingExtremes[identity] else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name) of more than two \(typeName(of: type)) values",
                alternative: "nest the calls, as in \(name)(\(name)(a, b), c)"
            )
        }
        let function = name == "min" ? extremes.minimum : extremes.maximum
        return Expr(.call(function, values), type: type, position: at)
    }

    private func makeOrderingExtremes(of type: TypeRef, at position: Int32) -> (minimum: FunctionDecl, maximum: FunctionDecl) {
        (orderingExtreme("min", type: type, comparison: .less, at: position), orderingExtreme("max", type: type, comparison: .greaterOrEqual, at: position))
    }

    private func orderingExtreme(_ name: String, type: TypeRef, comparison: ComparisonOperator, at position: Int32) -> FunctionDecl {
        let function = FunctionDecl(name: name, position: position)
        let x = Variable(name: "x", isMutable: false, type: type, owner: function)
        let y = Variable(name: "y", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: x, defaultValue: nil), Parameter(label: nil, variable: y, defaultValue: nil)]
        function.result = type
        let first = Expr(.variable(x), type: type, position: position)
        let second = Expr(.variable(y), type: type, position: position)
        let test = Expr(.comparison(comparison, second, first), type: .bool, position: position)
        let choice = Expr(.ternary(test, second, first), type: type, position: position)
        function.body = [.returnValue(choice, position: position)]
        allFunctions.append(function)
        return function
    }
}
