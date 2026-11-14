import EngineDiagnostics
import EngineIR
import SwiftSyntax

enum PredicateLoop {
    case contains
    case first
    case allSatisfy
    case filter
}

extension Resolver {
    func isPredicateCall(_ callArguments: CallArguments) -> Bool {
        guard callArguments.items.count == 1, let argument = callArguments.items.first else { return false }
        return argument.label == "where" || argument.isTrailingClosure
    }

    private func functionArgument(_ callArguments: CallArguments, labels: Set<String?>, type: TypeRef, name: String, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, labels.contains(argument.label),
              argument.label != nil || argument.isTrailingClosure || !labels.contains("where") else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one closure")
        }
        return try coerce(try expression(argument.value, expected: type), to: type, syntax: argument.value)
    }

    private func loopValue(
        base: Expr,
        element: TypeRef,
        function: Expr,
        functionResult: TypeRef,
        result: Variable,
        initial: Expr,
        at: Int32,
        body: (_ element: Expr, _ call: Expr, _ loop: JumpTarget) -> [Stmt]
    ) -> Expr {
        let array = Variable(name: "$array", isMutable: false, type: base.type, owner: currentFunction)
        let callee = Variable(name: "$body", isMutable: false, type: function.type, owner: currentFunction)
        let item = Variable(name: "$element", isMutable: false, type: element, owner: currentFunction)
        let itemExpr = Expr(.variable(item), type: element, position: at)
        let loop = JumpTarget()
        let call = Expr(.closureCall(Expr(.variable(callee), type: function.type, position: at), [itemExpr]), type: functionResult, position: at)
        let statements: [Stmt] = [
            .declare(array, base),
            .declare(callee, function),
            .assign(target: Expr(.variable(result), type: result.type, position: at), value: initial, position: at),
            .forArray(item, array: Expr(.variable(array), type: base.type, position: at), body: body(itemExpr, call, loop), target: loop),
        ]
        return Expr(.viewStatements(statements, result: result), type: result.type, position: at)
    }

    func predicateLoop(_ kind: PredicateLoop, base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels: Set<String?> = kind == .allSatisfy || kind == .filter ? [nil] : [nil, "where"]
        let function = try functionArgument(callArguments, labels: labels, type: .function(parameters: [element], result: .bool), name: "predicate", at: at)
        let resultType: TypeRef
        let initial: Expr
        switch kind {
        case .contains:
            resultType = .bool
            initial = Expr(.boolLiteral(false), type: .bool, position: at)
        case .allSatisfy:
            resultType = .bool
            initial = Expr(.boolLiteral(true), type: .bool, position: at)
        case .first:
            resultType = .optional(element)
            initial = Expr(.nilLiteral, type: .optional(element), position: at)
        case .filter:
            resultType = base.type
            initial = Expr(.arrayLiteral([]), type: base.type, position: at)
        }
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: resultType, position: at)
        func stop(with value: Expr, loop: JumpTarget) -> [Stmt] {
            [.assign(target: resultExpr, value: value, position: at), .breakTo(loop)]
        }
        return loopValue(base: base, element: element, function: function, functionResult: .bool, result: result, initial: initial, at: at) { item, call, loop in
            switch kind {
            case .contains:
                return [.ifElse([.boolean(call)], then: stop(with: Expr(.boolLiteral(true), type: .bool, position: at), loop: loop), otherwise: [])]
            case .allSatisfy:
                let failed = Expr(.logicalNot(call), type: .bool, position: at)
                return [.ifElse([.boolean(failed)], then: stop(with: Expr(.boolLiteral(false), type: .bool, position: at), loop: loop), otherwise: [])]
            case .first:
                return [.ifElse([.boolean(call)], then: stop(with: Expr(.optionalWrap(item), type: resultType, position: at), loop: loop), otherwise: [])]
            case .filter:
                let append = Expr(.builtin(.arrayAppend, [resultExpr, item]), type: .void, position: at)
                return [.ifElse([.boolean(call)], then: [.expression(append)], otherwise: [])]
            }
        }
    }

    func mapLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let mapped = solver.fresh()
        let function = try functionArgument(callArguments, labels: [nil], type: .function(parameters: [element], result: mapped), name: "map", at: at)
        let resultType = TypeRef.array(mapped)
        deferredChecks.append(.inferred(resultType, item: "map result", position: at))
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: resultType, position: at)
        let initial = Expr(.arrayLiteral([]), type: resultType, position: at)
        return loopValue(base: base, element: element, function: function, functionResult: mapped, result: result, initial: initial, at: at) { _, call, _ in
            [.expression(Expr(.builtin(.arrayAppend, [resultExpr, call]), type: .void, position: at))]
        }
    }

    func reduceLoop(base: Expr, element: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if callArguments.items.first?.label == "into" {
            throw failure(.unsupportedMember, at: at, item: "reduce(into:_:)", alternative: "use reduce(_:_:) with a closure that returns the new value")
        }
        guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
            throw failure(.wrongArguments, at: at, item: "reduce takes an initial value and a closure")
        }
        let initial = try expression(callArguments.items[0].value)
        let accumulated = initial.type
        let functionType = TypeRef.function(parameters: [accumulated, element], result: accumulated)
        let closureSyntax = callArguments.items[1].value
        let function = try coerce(try expression(closureSyntax, expected: functionType), to: functionType, syntax: closureSyntax)
        let result = Variable(name: "", isMutable: true, type: accumulated, owner: currentFunction)
        let resultExpr = Expr(.variable(result), type: accumulated, position: at)
        let array = Variable(name: "$array", isMutable: false, type: base.type, owner: currentFunction)
        let callee = Variable(name: "$body", isMutable: false, type: functionType, owner: currentFunction)
        let item = Variable(name: "$element", isMutable: false, type: element, owner: currentFunction)
        let call = Expr(.closureCall(
            Expr(.variable(callee), type: functionType, position: at),
            [resultExpr, Expr(.variable(item), type: element, position: at)]
        ), type: accumulated, position: at)
        let statements: [Stmt] = [
            .declare(array, base),
            .assign(target: resultExpr, value: initial, position: at),
            .declare(callee, function),
            .forArray(item, array: Expr(.variable(array), type: base.type, position: at), body: [
                .assign(target: resultExpr, value: call, position: at),
            ], target: JumpTarget()),
        ]
        return Expr(.viewStatements(statements, result: result), type: accumulated, position: at)
    }
}
