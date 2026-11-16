import EngineDiagnostics
import EngineIR
import SwiftSyntax

let indexSetTypeName = "IndexSet"

private let indexSetMethods: Set<String> = [
    "map", "compactMap", "forEach", "reduce", "contains", "allSatisfy", "first", "min", "max", "sorted",
]
private let indexSetInitializerAlternative = "write IndexSet(integer: 2), IndexSet([1, 3]) or IndexSet()"
private let indexSetMemberAlternative = "read count, isEmpty, first, last or contains(_:), or loop over it with for index in offsets"

extension Resolver {
    var indexSetType: TypeRef {
        .sequence(.indexSet, .int)
    }

    func isIndexSetName(_ name: String) -> Bool {
        importsSwiftUI && name == indexSetTypeName && nominalType(named: name) == nil
    }

    func indexSetInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count <= 1 else {
            throw failure(.unsupportedMember, at: at, item: "IndexSet(\(labels(of: callArguments)))", alternative: indexSetInitializerAlternative)
        }
        guard let argument = callArguments.items.first else {
            return indexSet(from: Expr(.arrayLiteral([]), type: .array(.int), position: at), at: at)
        }
        switch argument.label {
        case "integer":
            let value = try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
            return indexSet(from: Expr(.arrayLiteral([value]), type: .array(.int), position: at), at: at)
        case nil:
            let value = try expression(argument.value, expected: .array(.int))
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            guard let integers = iterableArray(value), solver.unify(integers.element, .int) else {
                throw failure(.typeMismatch, at: position(of: argument.value), item: "IndexSet of \(solver.describe(value.type))", alternative: "pass an array of Int, as in IndexSet([1, 3])")
            }
            return indexSet(from: integers.array, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "IndexSet(\(labels(of: callArguments)))", alternative: indexSetInitializerAlternative)
        }
    }

    private func labels(of callArguments: CallArguments) -> String {
        callArguments.items.map { "\($0.label ?? "_"):" }.joined()
    }

    private func indexSet(from integers: Expr, at: Int32) -> Expr {
        library(.indexSetFromIntegers, [integers], indexSetType, at: at)
    }

    func indexSetMethodIsSupported(_ name: String) -> Bool {
        indexSetMethods.contains(name)
    }

    func unsupportedIndexSetMember(_ name: String, at: Int32) -> ResolveAbort {
        failure(.unsupportedMember, at: at, item: "IndexSet.\(name)", alternative: indexSetMemberAlternative)
    }

    func offsetArrayMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        let labels = callArguments.items.map(\.label)
        switch name {
        case "remove" where labels == ["atOffsets"]:
            try requireMutable(base, at: at, item: "remove(atOffsets:) on an immutable array")
            let offsets = try offsetsArgument(callArguments.items[0])
            return library(.arrayRemoveAtOffsets, [base, offsets], .void, at: at)
        case "move" where labels == ["fromOffsets", "toOffset"]:
            try requireMutable(base, at: at, item: "move(fromOffsets:toOffset:) on an immutable array")
            let offsets = try offsetsArgument(callArguments.items[0])
            let destination = try coerce(try expression(callArguments.items[1].value, expected: .int), to: .int, syntax: callArguments.items[1].value)
            return library(.arrayMoveFromOffsets, [base, offsets, destination], .void, at: at)
        case "move":
            throw failure(.wrongArguments, at: at, item: "move takes fromOffsets: an IndexSet and toOffset: an index")
        default:
            return nil
        }
    }

    private func offsetsArgument(_ argument: CallArgument) throws -> Expr {
        let offsets = try coerce(try expression(argument.value, expected: indexSetType), to: indexSetType, syntax: argument.value)
        return asArray(offsets, element: .int)
    }
}
