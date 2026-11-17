import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let deferredAlternative = "declare it with its type right before an if with an else or a switch that assigns it once at the top of every branch, or give it an initial value"

struct InitializingBranch {
    let position: Int32
    let statements: CodeBlockItemListSyntax
}

struct DeferredDeclaration {
    let node: VariableDeclSyntax
    let name: String
    let isMutable: Bool
    let type: TypeSyntax
    let statement: ExprSyntax
}

extension Resolver {
    func deferredDeclaration(_ item: CodeBlockItemSyntax, assignedBy next: CodeBlockItemSyntax) -> DeferredDeclaration? {
        guard case .decl(let declaration) = item.item, let node = declaration.as(VariableDeclSyntax.self),
              node.attributes.isEmpty, node.modifiers.isEmpty, node.bindings.count == 1, let binding = node.bindings.first,
              binding.initializer == nil, binding.accessorBlock == nil, let annotation = binding.typeAnnotation,
              let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
              let statement = branchingStatement(next) else {
            return nil
        }
        let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var)
        return DeferredDeclaration(node: node, name: name, isMutable: isMutable, type: annotation.type, statement: statement)
    }

    func resolveDeferredInitialization(_ declaration: DeferredDeclaration, assignedBy next: CodeBlockItemSyntax, into resolved: inout [Stmt]) throws {
        let name = declaration.name
        let at = position(of: declaration.node)
        do {
            try checkInitializingBranches(of: declaration)
            let type = try resolveType(declaration.type)
            let pending = Variable(name: "\(name).pending", isMutable: true, type: .optional(type), owner: currentFunction)
            resolved.append(.declare(pending, Expr(.nilLiteral, type: .optional(type), position: at)))
            let outer = deferredInitializations[name]
            deferredInitializations[name] = pending
            let statement = Result { try expressionStatement(declaration.statement) }
            deferredInitializations[name] = outer
            resolved.append(try statement.get())
            let variable = Variable(name: name, isMutable: declaration.isMutable, type: type, owner: currentFunction)
            declare(variable, at: at)
            let stored = Expr(.variable(pending), type: .optional(type), position: at)
            resolved.append(.declare(variable, Expr(.forceUnwrap(stored), type: type, position: at)))
        } catch {
            if scope.variables[name] == nil {
                scope.variables[name] = Variable(name: name, isMutable: declaration.isMutable, type: solver.freshPoison(), owner: currentFunction)
            }
            throw error
        }
    }

    func initialAssignment(of pending: Variable, value: FoldedExpr, at: Int32) throws -> Stmt {
        guard case .optional(let type) = pending.type else { throw ResolveAbort() }
        let source = try resolveFolded(value, expected: type)
        let converted = try coerceResolved(source, to: type, at: value.position(using: self))
        let target = Expr(.variable(pending), type: pending.type, position: at)
        return .assign(target: target, value: Expr(.optionalWrap(converted), type: pending.type, position: at), position: at)
    }

    private func branchingStatement(_ item: CodeBlockItemSyntax) -> ExprSyntax? {
        let value: ExprSyntax
        switch item.item {
        case .expr(let expression):
            value = expression
        case .stmt(let statement):
            guard let expression = statement.as(ExpressionStmtSyntax.self)?.expression else { return nil }
            value = expression
        case .decl:
            return nil
        }
        return value.is(IfExprSyntax.self) || value.is(SwitchExprSyntax.self) ? value : nil
    }

    private func checkInitializingBranches(of declaration: DeferredDeclaration) throws {
        let name = declaration.name
        let statement = declaration.statement
        guard let branches = initializingBranches(of: statement) else {
            throw failure(.unsupportedSyntax, at: position(of: statement), item: "if without an else that assigns '\(name)'", alternative: deferredAlternative)
        }
        var assignments = 0
        for branch in branches {
            let count = branch.statements.filter { isInitialAssignment($0, to: name) }.count
            if count == 1 {
                assignments += 1
            } else if count > 1 || !exitsScope(branch.statements.last) {
                throw failure(.unsupportedSyntax, at: branch.position, item: "a branch that does not assign '\(name)' exactly once at its top level", alternative: deferredAlternative)
            }
        }
        let mentions = statement.tokens(viewMode: .sourceAccurate).filter { $0.tokenKind == .identifier(name) }.count
        if mentions != assignments {
            throw failure(.unsupportedSyntax, at: position(of: statement), item: "'\(name)' used inside the statement that initializes it", alternative: deferredAlternative)
        }
        if containsJump(statement) {
            throw failure(.unsupportedSyntax, at: position(of: statement), item: "break or continue inside the statement that initializes '\(name)'", alternative: deferredAlternative)
        }
    }

    private func initializingBranches(of statement: ExprSyntax) -> [InitializingBranch]? {
        if let node = statement.as(SwitchExprSyntax.self) {
            return node.cases.compactMap { $0.as(SwitchCaseSyntax.self) }.map { InitializingBranch(position: position(of: $0), statements: $0.statements) }
        }
        var branches: [InitializingBranch] = []
        var current = statement.as(IfExprSyntax.self)
        while let node = current {
            branches.append(InitializingBranch(position: position(of: node.body), statements: node.body.statements))
            switch node.elseBody {
            case .ifExpr(let next):
                current = next
            case .codeBlock(let block):
                branches.append(InitializingBranch(position: position(of: block), statements: block.statements))
                current = nil
            case nil:
                return nil
            }
        }
        return branches
    }

    private func isInitialAssignment(_ item: CodeBlockItemSyntax, to name: String) -> Bool {
        guard case .expr(let value) = item.item, let sequence = value.as(SequenceExprSyntax.self) else { return false }
        let elements = Array(sequence.elements)
        guard elements.count >= 3, elements[0].as(DeclReferenceExprSyntax.self)?.baseName.text == name,
              elements[0].as(DeclReferenceExprSyntax.self)?.argumentNames == nil, elements[1].is(AssignmentExprSyntax.self) else {
            return false
        }
        return !elements.dropFirst(2).contains { $0.is(AssignmentExprSyntax.self) }
    }

    private func exitsScope(_ item: CodeBlockItemSyntax?) -> Bool {
        guard case .stmt(let statement) = item?.item else { return false }
        return statement.is(ReturnStmtSyntax.self) || statement.is(ThrowStmtSyntax.self)
    }

    private func containsJump(_ statement: ExprSyntax) -> Bool {
        statement.tokens(viewMode: .sourceAccurate).contains { token in
            [.keyword(.break), .keyword(.continue), .keyword(.fallthrough)].contains(token.tokenKind)
        }
    }
}
