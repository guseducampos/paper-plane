import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let staticValueAPI = -11
private let defaultAnimationName = "default"
private let withAnimationAlternative = "write withAnimation { ... } or withAnimation(.easeInOut) { ... } around the state changes"

extension Resolver {
    func withAnimationCall(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        let items = callArguments.items
        if let labeled = items.first(where: { $0.label != nil }) {
            throw failure(.unsupportedMember, at: labeled.position, item: "withAnimation with \(labeled.label ?? "")", alternative: withAnimationAlternative)
        }
        guard (1...2).contains(items.count), let bodyArgument = items.last else {
            throw failure(.wrongArguments, at: at, item: "withAnimation takes an animation and a closure", alternative: withAnimationAlternative)
        }
        let request: Expr
        if items.count == 2, let animation = try optionalAnimation(items[0].value) {
            request = library(.requestAnimation, [animation], .void, at: at)
        } else if items.count == 2 {
            request = library(.requestPlainTransaction, [], .void, at: at)
        } else {
            request = library(.requestAnimation, [try defaultAnimation(at: at)], .void, at: at)
        }
        let resultType = solver.fresh()
        let bodyType = TypeRef.function(parameters: [], result: resultType)
        let body = try coerce(try expression(bodyArgument.value, expected: bodyType), to: bodyType, syntax: bodyArgument.value)
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let statements: [Stmt] = [
            .expression(request),
            .assign(target: Expr(.variable(result), type: resultType, position: at), value: Expr(.closureCall(body, []), type: resultType, position: at), position: at),
        ]
        return Expr(.viewStatements(statements, result: result), type: resultType, position: at)
    }

    private func defaultAnimation(at: Int32) throws -> Expr {
        guard let index = swiftUIValues[animationTypeName]?.firstIndex(of: defaultAnimationName) else { throw ResolveAbort() }
        let literal = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        return Expr(.view(api: staticValueAPI, arguments: [literal]), type: .swiftUIValue(animationTypeName), position: at)
    }
}
