import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let editingModifiers: Set<String> = ["onDelete", "onMove"]
private let onDeleteAlternative = "write ForEach(items) { item in ... }.onDelete { offsets in items.remove(atOffsets: offsets) }"
private let onMoveAlternative = "write ForEach(items) { item in ... }.onMove { source, destination in items.move(fromOffsets: source, toOffset: destination) }"

private struct EditingRequest {
    let name: String
    let call: FunctionCallExprSyntax
}

private struct EditingClosures {
    var delete: Expr?
    var move: Expr?
    var moveWrittenFirst = false
}

extension Resolver {
    func isListEditingModifier(_ name: String) -> Bool {
        editingModifiers.contains(name)
    }

    func listEditing(_ member: MemberAccessExprSyntax, _ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        var requests = [EditingRequest(name: member.declName.baseName.text, call: call)]
        var receiver = member.base
        while let inner = receiver?.as(FunctionCallExprSyntax.self), let innerMember = inner.calledExpression.as(MemberAccessExprSyntax.self),
              isListEditingModifier(innerMember.declName.baseName.text), innerMember.declName.argumentNames == nil {
            requests.insert(EditingRequest(name: innerMember.declName.baseName.text, call: inner), at: 0)
            receiver = innerMember.base
        }
        guard let receiverSyntax = receiver, isForEachCall(receiverSyntax) else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "\(member.declName.baseName.text) on a view that is not a ForEach",
                alternative: member.declName.baseName.text == "onMove" ? onMoveAlternative : onDeleteAlternative
            )
        }
        let rows = try viewExpression(receiverSyntax).expression
        editedRowExpressions.insert(ObjectIdentifier(rows))
        guard case .forEachViews = rows.kind else {
            throw failure(.unsupportedMember, at: at, item: "\(member.declName.baseName.text) on this ForEach", alternative: onDeleteAlternative)
        }
        var closures = EditingClosures()
        for request in requests {
            let requestAt = position(of: request.call)
            if request.name == "onDelete" {
                guard closures.delete == nil else {
                    throw failure(.unsupportedSyntax, at: requestAt, item: "onDelete written twice on one ForEach", alternative: "keep one onDelete")
                }
                closures.delete = try editingAction(request.call, label: "perform", parameters: [indexSetType], alternative: onDeleteAlternative, at: requestAt)
            } else {
                guard closures.move == nil else {
                    throw failure(.unsupportedSyntax, at: requestAt, item: "onMove written twice on one ForEach", alternative: "keep one onMove")
                }
                closures.moveWrittenFirst = closures.delete == nil
                closures.move = try editingAction(request.call, label: "perform", parameters: [indexSetType, .int], alternative: onMoveAlternative, at: requestAt)
            }
        }
        return editableRows(rows, closures: closures, at: at)
    }

    private func isForEachCall(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) else {
            return false
        }
        return callee.baseName.text == "ForEach" && isUnshadowedTypeName("ForEach")
    }

    private func editingAction(_ call: FunctionCallExprSyntax, label: String, parameters: [TypeRef], alternative: String, at: Int32) throws -> Expr {
        var written: [(label: String?, syntax: ExprSyntax)] = call.arguments.map { ($0.label?.text, $0.expression) }
        if let trailing = call.trailingClosure {
            written.append((nil, ExprSyntax(trailing)))
        }
        guard call.additionalTrailingClosures.isEmpty, written.count == 1, let argument = written.first,
              argument.label == label || (argument.label == nil && call.trailingClosure != nil) else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of \(text(of: call.calledExpression))", alternative: alternative)
        }
        if argument.syntax.is(NilLiteralExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: argument.syntax), item: "\(label): nil", alternative: "leave the modifier out")
        }
        let type = TypeRef.function(parameters: parameters, result: .void)
        return try coerce(try expression(argument.syntax, expected: type), to: type, syntax: argument.syntax)
    }

    private var listEditingPending: Variable {
        if let listEditingPendingOffsets { return listEditingPendingOffsets }
        let pending = Variable(name: "listEditing.pending", isMutable: true, type: .array(.int), owner: main)
        pending.isGlobal = true
        pending.isFileScope = true
        listEditingPendingOffsets = pending
        return pending
    }

    func finishListEditing() {
        guard let listEditingPendingOffsets else { return }
        main.body = [.declare(listEditingPendingOffsets, Expr(.arrayLiteral([]), type: .array(.int), position: 0))] + main.body
    }

    private func editableRows(_ rows: Expr, closures: EditingClosures, at: Int32) -> Expr {
        let pending = listEditingPending
        var statements: [Stmt] = []
        let local = { (type: TypeRef, mutable: Bool) in Variable(name: "", isMutable: mutable, type: type, owner: self.currentFunction) }
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: at) }
        let integer = { (value: Int) in Expr(.integerLiteral(value, Double(value)), type: .int, position: at) }
        let pendingCount = { Expr(.builtin(.arrayCount, [read(pending)]), type: .int, position: at) }
        let clearPending = { Stmt.assign(target: read(pending), value: Expr(.arrayLiteral([]), type: .array(.int), position: at), position: at) }
        let heldRows = local(.view, false)
        statements.append(.declare(heldRows, rows))
        let heldDelete = closures.delete.map { (local($0.type, false), $0) }
        let heldMove = closures.move.map { (local($0.type, false), $0) }
        let heldInWrittenOrder = closures.moveWrittenFirst ? [heldMove, heldDelete] : [heldDelete, heldMove]
        for (held, action) in heldInWrittenOrder.compactMap({ $0 }) {
            statements.append(.declare(held, action))
        }
        let deleteCommit = heldDelete.map { held, _ -> Expr in
            return editingClosure(named: "commitDelete", capturing: [held], at: at) { function in
                let offsets = Variable(name: "", isMutable: false, type: self.indexSetType, owner: function)
                let hasOffsets = Expr(.comparison(.greater, pendingCount(), integer(0)), type: .bool, position: at)
                return [.ifElse(
                    [.boolean(hasOffsets)],
                    then: [
                        .declare(offsets, self.library(.indexSetFromIntegers, [read(pending)], self.indexSetType, at: at)),
                        clearPending(),
                        .expression(Expr(.closureCall(read(held), [read(offsets)]), type: .void, position: at)),
                    ],
                    otherwise: []
                )]
            }
        }
        let moveCommit = heldMove.map { held, _ -> Expr in
            return editingClosure(named: "commitMove", capturing: [held], at: at) { function in
                let destination = Variable(name: "", isMutable: false, type: .int, owner: function)
                let offsets = Variable(name: "", isMutable: false, type: self.indexSetType, owner: function)
                let hasOffsets = Expr(.comparison(.greater, pendingCount(), integer(1)), type: .bool, position: at)
                return [.ifElse(
                    [.boolean(hasOffsets)],
                    then: [
                        .declare(destination, Expr(.builtin(.arrayRemoveLast, [read(pending)]), type: .int, position: at)),
                        .declare(offsets, self.library(.indexSetFromIntegers, [read(pending)], self.indexSetType, at: at)),
                        clearPending(),
                        .expression(Expr(.closureCall(read(held), [read(offsets), read(destination)]), type: .void, position: at)),
                    ],
                    otherwise: [clearPending()]
                )]
            }
        }
        let result = local(.view, true)
        let node = Expr(.view(api: listEditingViewAPI, arguments: [read(heldRows), nil, deleteCommit, moveCommit]), type: .view, position: at)
        statements.append(.assign(target: read(result), value: node, position: at))
        return Expr(.viewStatements(statements, result: result), type: .view, position: at)
    }

    private func editingClosure(named name: String, capturing captured: [Variable], at: Int32, body: (FunctionDecl) -> [Stmt]) -> Expr {
        let function = FunctionDecl(name: name, position: at)
        function.parent = currentFunction
        function.result = .void
        for variable in captured {
            variable.isCaptured = true
        }
        function.captures = captured
        function.body = body(function)
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }
}
