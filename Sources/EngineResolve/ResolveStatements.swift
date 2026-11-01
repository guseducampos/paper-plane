import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func statements(_ syntax: CodeBlockItemListSyntax, isTopLevel: Bool) -> [Stmt] {
        var resolved: [Stmt] = []
        resolved.reserveCapacity(syntax.count)
        for item in syntax {
            let start = solver.variableCount
            do {
                try statement(item, isTopLevel: isTopLevel, into: &resolved)
            } catch {
                deferredChecks.removeAll()
            }
            finishStatement(typeVariablesFrom: start)
        }
        return resolved
    }

    private func mergeInitialization(_ outcomes: [InitializationState], fallback: InitializationState) {
        guard !outcomes.isEmpty else {
            initialization = fallback
            return
        }
        initialization = InitializationState(
            unassigned: outcomes.reduce(into: Set<String>()) { $0.formUnion($1.unassigned) },
            maybeAssigned: outcomes.reduce(into: Set<String>()) { $0.formUnion($1.maybeAssigned) }
        )
    }

    private func withLoopInitialization<T>(_ body: () throws -> T) rethrows -> T {
        let before = initialization
        initializerLoopDepth += 1
        defer {
            initializerLoopDepth -= 1
            initialization.unassigned = before.unassigned
        }
        return try body()
    }

    private func statement(_ item: CodeBlockItemSyntax, isTopLevel: Bool, into resolved: inout [Stmt]) throws {
        switch item.item {
        case .decl(let declaration):
            try declarationStatement(declaration, isTopLevel: isTopLevel, into: &resolved)
        case .stmt(let statement):
            resolved.append(try controlStatement(statement))
        case .expr(let value):
            resolved.append(try expressionStatement(value))
        }
    }

    private func declarationStatement(_ syntax: DeclSyntax, isTopLevel: Bool, into resolved: inout [Stmt]) throws {
        switch syntax.as(DeclSyntaxEnum.self) {
        case .variableDecl(let node):
            try variableDeclaration(node, into: &resolved)
        case .functionDecl(let node):
            if !isTopLevel {
                resolved.append(try localFunction(node))
            }
        case .structDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "nested struct declaration")
            }
        case .enumDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "nested enum declaration")
            }
        case .classDecl(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "class declaration", alternative: "use a struct")
        case .protocolDecl(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "protocol declaration")
        case .extensionDecl(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "extension declaration")
        case .importDecl(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "import \(text(of: node.path))")
        default:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "declaration \(syntax.kind)")
        }
    }

    private func variableDeclaration(_ node: VariableDeclSyntax, into resolved: inout [Stmt]) throws {
        if !node.attributes.isEmpty {
            throw failure(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
        }
        if let modifier = node.modifiers.first {
            throw failure(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(modifier.name.text)'")
        }
        let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var)
        for binding in node.bindings {
            let at = position(of: binding)
            let name: String
            switch binding.pattern.as(PatternSyntaxEnum.self) {
            case .identifierPattern(let pattern):
                name = pattern.identifier.text
            case .wildcardPattern:
                name = "_"
            case .tuplePattern(let pattern):
                throw failure(.unsupportedType, at: position(of: pattern), item: "tuple pattern \(text(of: pattern))")
            default:
                throw failure(.unsupportedSyntax, at: at, item: "pattern \(text(of: binding.pattern))")
            }
            if binding.accessorBlock != nil {
                poison(name, isMutable: isMutable, at: at)
                throw failure(.unsupportedSyntax, at: at, item: "computed local variable")
            }
            guard let initializer = binding.initializer?.value else {
                poison(name, isMutable: isMutable, at: at)
                throw failure(
                    .unsupportedSyntax,
                    at: at,
                    item: "declaration of '\(name)' without an initial value",
                    alternative: "give it an initial value"
                )
            }
            do {
                let annotation = try binding.typeAnnotation.map { try resolveType($0.type) }
                let value: Expr
                if let annotation {
                    value = try coerce(try expression(initializer, expected: annotation), to: annotation, syntax: initializer)
                } else {
                    value = try expression(initializer)
                }
                if solver.shallow(value.type) == .void, annotation == nil {
                    throw failure(.unsupportedType, at: at, item: "variable of type Void")
                }
                deferredChecks.append(.inferred(value.type, item: "'\(name)'", position: at))
                let variable = Variable(name: name, isMutable: isMutable, type: value.type, owner: currentFunction)
                declare(variable, at: at)
                resolved.append(.declare(variable, value))
            } catch {
                poison(name, isMutable: isMutable, at: at)
                throw error
            }
        }
    }

    private func poison(_ name: String, isMutable: Bool, at position: Int32) {
        guard scope.variables[name] == nil else { return }
        scope.variables[name] = Variable(name: name, isMutable: isMutable, type: solver.freshPoison(), owner: currentFunction)
    }

    private func localFunction(_ node: FunctionDeclSyntax) throws -> Stmt {
        let at = position(of: node)
        if node.genericParameterClause != nil {
            throw failure(.unsupportedSyntax, at: at, item: "generic function")
        }
        let function = FunctionDecl(name: node.name.text, position: at)
        function.parent = currentFunction
        allFunctions.append(function)

        let functionScope = Scope(parent: scope)
        try fillSignature(of: function, node.signature.parameterClause, node.signature.returnClause, scope: functionScope)
        guard let body = node.body else {
            throw failure(.unsupportedSyntax, at: at, item: "function without a body")
        }

        let variable = Variable(name: function.name, isMutable: false, type: function.functionType, owner: currentFunction)
        variable.localFunction = function
        declare(variable, at: at)
        resolveBody(of: function, statementsOf: body.statements, scope: functionScope)

        let otherCaptures = function.captures.filter { $0 !== variable }
        if otherCaptures.isEmpty {
            function.isStaticallyCallable = true
            function.captures = []
        } else if function.captures.count != otherCaptures.count {
            function.selfReference = variable
        }
        return .localFunction(variable, function)
    }

    private func expressionStatement(_ value: ExprSyntax) throws -> Stmt {
        if let node = value.as(IfExprSyntax.self) {
            return try ifStatement(node)
        }
        if let node = value.as(SwitchExprSyntax.self) {
            return try switchStatement(node)
        }
        if let call = value.as(FunctionCallExprSyntax.self), let delegation = try delegatingInitializer(call) {
            return delegation
        }
        if let sequence = value.as(SequenceExprSyntax.self) {
            let folded = try fold(sequence)
            if case .assignment(let operatorName, let target, let source, let at) = folded {
                return try assignment(operatorName, target: target, value: source, at: at)
            }
            return .expression(try resolveFolded(folded, expected: nil))
        }
        return .expression(try expression(value))
    }

    private func assignment(_ operatorName: String, target: FoldedExpr, value: FoldedExpr, at: Int32) throws -> Stmt {
        if case .leaf(let leaf) = target, leaf.is(DiscardAssignmentExprSyntax.self) {
            return .expression(try resolveFolded(value, expected: nil))
        }
        let context = OptionalChainContext()
        isResolvingAssignmentTarget = operatorName == "="
        chain = context
        let resolvedTarget = Result { try resolveFolded(target, expected: nil) }
        chain = nil
        isResolvingAssignmentTarget = false
        let place = try resolvedTarget.get()
        try requireMutable(place, at: at, item: text(of: target))
        var statement = try storeStatement(operatorName, place: place, value: value, at: at)
        for link in context.links.reversed() {
            statement = .optionalChained(base: link.base, binding: link.binding, body: [statement])
        }
        return statement
    }

    private func delegatingInitializer(_ node: FunctionCallExprSyntax) throws -> Stmt? {
        guard let selfVariable = initializerSelf, let member = node.calledExpression.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "init", member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self",
              case .structure(let structure) = solver.shallow(selfVariable.type) else {
            return nil
        }
        let at = position(of: node)
        guard scope.parent?.selfVariable === selfVariable, !currentFunction.delegatesInitialization,
              initialization.maybeAssigned.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "self.init must run once, before any field is assigned, at the top of the initializer")
        }
        let value = try structInitializerCall(structure, node, at: at)
        currentFunction.delegatesInitialization = true
        initialization = InitializationState(maybeAssigned: Set(structure.fields.map(\.name)))
        let target = Expr(.variable(selfVariable), type: selfVariable.type, position: at)
        return .assign(target: target, value: value, position: at)
    }

    private func storeStatement(_ operatorName: String, place: Expr, value: FoldedExpr, at: Int32) throws -> Stmt {
        if operatorName == "=" {
            let source = try resolveFolded(value, expected: place.type)
            let converted = try coerceResolved(source, to: place.type, at: value.position(using: self))
            try markInitializerFieldAssigned(place, at: at)
            return .assign(target: place, value: converted, position: at)
        }
        guard let arithmetic = compoundOperators[operatorName] else {
            throw failure(.unsupportedSyntax, at: at, item: "operator \(operatorName)")
        }
        let source = try resolveFolded(value, expected: place.type)
        let converted = try coerceResolved(source, to: place.type, at: value.position(using: self))
        let name = String(operatorName.dropLast())
        deferredChecks.append(.arithmetic(place.type, operatorName: name, position: at))
        deferredChecks.append(.constantArithmetic(arithmetic, place, converted, position: at))
        if arithmetic == .remainder, !solver.unify(place.type, .int) {
            throw failure(.typeMismatch, at: at, item: "'%=' requires Int")
        }
        return .compoundAssign(arithmetic, target: place, value: converted, position: at)
    }

    private func markInitializerFieldAssigned(_ place: Expr, at: Int32) throws {
        guard let selfVariable = initializerSelf, case .structure(let structure) = solver.shallow(selfVariable.type) else {
            return
        }
        if case .variable(let variable) = place.kind, variable === selfVariable {
            initialization = InitializationState(maybeAssigned: Set(structure.fields.map(\.name)))
            return
        }
        guard case .field(let base, let index) = place.kind, case .variable(let variable) = base.kind,
              variable === selfVariable else {
            try rejectPartialFieldWrite(place, selfVariable: selfVariable, structure: structure, at: at)
            return
        }
        let field = structure.fields[index]
        let isRepeatedWrite = field.hasDefault || initialization.maybeAssigned.contains(field.name) || initializerLoopDepth > 0
        if !field.isMutable, isRepeatedWrite {
            throw failure(.immutableAssignment, at: at, item: "'\(field.name)' may only be initialized once")
        }
        initialization.unassigned.remove(field.name)
        initialization.maybeAssigned.insert(field.name)
    }

    private func rejectPartialFieldWrite(_ place: Expr, selfVariable: Variable, structure: StructDecl, at: Int32) throws {
        var current = place
        while true {
            switch current.kind {
            case .field(let base, let index):
                if case .variable(let variable) = base.kind, variable === selfVariable,
                   initialization.unassigned.contains(structure.fields[index].name) {
                    throw failure(.unsupportedSyntax, at: at, item: "'\(structure.fields[index].name)' read before it is initialized")
                }
                current = base
            case .subscriptGet(let base, _):
                current = base
            default:
                return
            }
        }
    }

    func requireMutable(_ place: Expr, at position: Int32, item: String) throws {
        switch place.kind {
        case .variable(let variable):
            if let base = chainBases[ObjectIdentifier(variable)] {
                try requireMutable(base, at: position, item: item)
                return
            }
            guard variable.isMutable else {
                throw failure(.immutableAssignment, at: position, item: "'\(variable.name)' is immutable")
            }
        case .field(let base, let index):
            if case .structure(let structure) = solver.shallow(base.type) {
                let field = structure.fields[index]
                let isInitializerWrite: Bool
                if case .variable(let variable) = base.kind, variable === initializerSelf {
                    isInitializerWrite = true
                } else {
                    isInitializerWrite = false
                }
                if !field.isMutable && !isInitializerWrite {
                    throw failure(.immutableAssignment, at: position, item: "'\(field.name)' is a let constant")
                }
            }
            try requireMutable(base, at: position, item: item)
        case .subscriptGet(let base, _):
            try requireMutable(base, at: position, item: item)
        default:
            throw failure(.immutableAssignment, at: position, item: "\(item) is not assignable")
        }
    }

    private func controlStatement(_ syntax: StmtSyntax) throws -> Stmt {
        switch syntax.as(StmtSyntaxEnum.self) {
        case .expressionStmt(let node):
            return try expressionStatement(node.expression)
        case .guardStmt(let node):
            return try guardStatement(node)
        case .whileStmt(let node):
            return try whileStatement(node)
        case .repeatStmt(let node):
            return try repeatStatement(node)
        case .forStmt(let node):
            return try forStatement(node)
        case .returnStmt(let node):
            return try returnStatement(node)
        case .breakStmt(let node):
            return .breakTo(try jumpTarget(label: node.label?.text, requiresLoop: false, at: position(of: node)))
        case .continueStmt(let node):
            return .continueTo(try jumpTarget(label: node.label?.text, requiresLoop: true, at: position(of: node)))
        case .labeledStmt(let node):
            if jumps.contains(where: { $0.label == node.label.text }) {
                throw failure(.ambiguous, at: position(of: node), item: "label '\(node.label.text)' is already in use")
            }
            pendingLabel = node.label.text
            defer { pendingLabel = nil }
            return try controlStatement(node.statement)
        default:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "statement \(syntax.kind)")
        }
    }

    private func jumpTarget(label: String?, requiresLoop: Bool, at: Int32) throws -> JumpTarget {
        for jump in jumps.reversed() {
            if let label {
                if jump.label == label { return jump.target }
            } else if jump.isLoop || !requiresLoop {
                return jump.target
            }
        }
        throw failure(.unsupportedSyntax, at: at, item: "jump with no enclosing target")
    }

    private func withJump<T>(_ target: JumpTarget, isLoop: Bool, _ body: () throws -> T) rethrows -> T {
        jumps.append(LabeledJump(label: pendingLabel, target: target, isLoop: isLoop))
        pendingLabel = nil
        defer { jumps.removeLast() }
        return try body()
    }

    private func returnStatement(_ node: ReturnStmtSyntax) throws -> Stmt {
        let at = position(of: node)
        if currentFunction === main {
            throw failure(.syntaxError, at: at, item: "return outside of a function")
        }
        let result = currentFunction.result
        if currentFunction.name == "init", currentFunction.selfVariable != nil, node.expression == nil {
            reportUnassignedFields(at: at)
            return .returnValue(nil, position: at)
        }
        guard let value = node.expression else {
            if !solver.unify(result, .void) {
                throw failure(.typeMismatch, at: at, item: "return with no value in function returning \(solver.describe(result))")
            }
            return .returnValue(nil, position: at)
        }
        let converted = try coerce(try expression(value, expected: result), to: result, syntax: value)
        return .returnValue(converted, position: at)
    }

    func conditions(_ list: ConditionElementListSyntax) throws -> [Condition] {
        try list.map { element in
            switch element.condition {
            case .expression(let value):
                return .boolean(try coerce(try expression(value, expected: .bool), to: .bool, syntax: value))
            case .optionalBinding(let binding):
                return try optionalBinding(binding)
            default:
                throw failure(.unsupportedSyntax, at: position(of: element), item: "condition \(text(of: element))")
            }
        }
    }

    private func optionalBinding(_ node: OptionalBindingConditionSyntax) throws -> Condition {
        let at = position(of: node)
        let name: String
        if let identifier = node.pattern.as(IdentifierPatternSyntax.self) {
            name = identifier.identifier.text
        } else if text(of: node.pattern) == "_" {
            name = "_"
        } else {
            throw failure(.unsupportedSyntax, at: at, item: "pattern \(text(of: node.pattern))")
        }
        let value: Expr
        if let initializer = node.initializer?.value {
            value = try expression(initializer)
        } else {
            guard let lookupResult = lookup(name), case .variable(let variable) = lookupResult else {
                throw failure(.unknownName, at: at, item: name)
            }
            recordUse(of: variable)
            value = Expr(.variable(variable), type: variable.type, position: at)
        }
        guard case .optional(let wrapped) = solver.shallow(value.type) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "initializer for conditional binding must be optional, got \(solver.describe(value.type))")
        }
        var bound = wrapped
        if let annotation = node.typeAnnotation?.type {
            bound = try resolveType(annotation)
            if !solver.unify(bound, wrapped) {
                throw failure(.typeMismatch, at: at, item: "binding annotation does not match \(solver.describe(wrapped))")
            }
        }
        let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var)
        let variable = Variable(name: name, isMutable: isMutable, type: bound, owner: currentFunction)
        scope.variables[name] = variable
        return .optionalBinding(variable, value)
    }

    func block(_ syntax: CodeBlockSyntax) -> [Stmt] {
        withScope { statements(syntax.statements, isTopLevel: false) }
    }

    private func ifStatement(_ node: IfExprSyntax) throws -> Stmt {
        pendingLabel = nil
        return try withScope {
            let resolved = try conditions(node.conditions)
            let before = initialization
            let then = block(node.body)
            var outcomes = alwaysExits(then) ? [] : [initialization]
            initialization = before
            let otherwise = try elseBody(node)
            if !alwaysExits(otherwise) {
                outcomes.append(initialization)
            }
            mergeInitialization(outcomes, fallback: before)
            return .ifElse(resolved, then: then, otherwise: otherwise)
        }
    }

    private func elseBody(_ node: IfExprSyntax) throws -> [Stmt] {
        switch node.elseBody {
        case .none:
            return []
        case .ifExpr(let nested):
            return [try outerScoped { try ifStatement(nested) }]
        case .codeBlock(let body):
            return outerScopedBlock(body)
        }
    }

    private func outerScoped<T>(_ body: () throws -> T) rethrows -> T {
        let current = scope
        if let parent = scope.parent { scope = parent }
        defer { scope = current }
        return try body()
    }

    private func outerScopedBlock(_ body: CodeBlockSyntax) -> [Stmt] {
        outerScoped { block(body) }
    }

    private func guardStatement(_ node: GuardStmtSyntax) throws -> Stmt {
        let resolved = try conditions(node.conditions)
        let hidden = hiddenBindings(of: resolved)
        let before = initialization
        let otherwise = block(node.body)
        initialization = before
        restore(hidden)
        if !alwaysExits(otherwise, countingJumps: true) {
            throw failure(.missingReturn, at: position(of: node.body), item: "guard body must not fall through")
        }
        return .guardElse(resolved, otherwise: otherwise)
    }

    private func hiddenBindings(of resolved: [Condition]) -> [(String, Variable)] {
        var hidden: [(String, Variable)] = []
        for condition in resolved {
            if case .optionalBinding(let variable, _) = condition {
                hidden.append((variable.name, variable))
                scope.variables[variable.name] = nil
            }
        }
        return hidden
    }

    private func restore(_ hidden: [(String, Variable)]) {
        for (name, variable) in hidden {
            scope.variables[name] = variable
        }
    }

    private func whileStatement(_ node: WhileStmtSyntax) throws -> Stmt {
        let target = JumpTarget()
        return try withJump(target, isLoop: true) {
            try withScope {
                let resolved = try conditions(node.conditions)
                let body = withLoopInitialization { block(node.body) }
                return .whileLoop(resolved, body: body, target: target)
            }
        }
    }

    private func repeatStatement(_ node: RepeatStmtSyntax) throws -> Stmt {
        let target = JumpTarget()
        return try withJump(target, isLoop: true) {
            let body = withLoopInitialization { block(node.body) }
            let condition = try coerce(try expression(node.condition, expected: .bool), to: .bool, syntax: node.condition)
            return .repeatWhile(body: body, condition: condition, target: target)
        }
    }

    private func forStatement(_ node: ForStmtSyntax) throws -> Stmt {
        let at = position(of: node)
        if node.whereClause != nil || node.caseKeyword != nil || node.awaitKeyword != nil || node.tryKeyword != nil {
            throw failure(.unsupportedSyntax, at: at, item: "for-in clause in \(text(of: node.sequence))")
        }
        let target = JumpTarget()
        if let range = try rangeBounds(node.sequence) {
            let lower = try coerceResolved(range.lower, to: .int, at: at)
            let upper = try coerceResolved(range.upper, to: .int, at: at)
            return try withJump(target, isLoop: true) {
                try withScope {
                    let variable = try loopVariable(node.pattern, type: .int)
                    let body = withLoopInitialization { block(node.body) }
                    return .forRange(variable, lower: lower, upper: upper, inclusive: range.inclusive, body: body, target: target, position: at)
                }
            }
        }
        let sequence = try expression(node.sequence)
        guard case .array(let element) = solver.shallow(sequence.type) else {
            if solver.isPoisoned(sequence.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: position(of: node.sequence), item: "for-in over \(solver.describe(sequence.type))")
        }
        return try withJump(target, isLoop: true) {
            try withScope {
                let variable = try loopVariable(node.pattern, type: element)
                let body = withLoopInitialization { block(node.body) }
                return .forArray(variable, array: sequence, body: body, target: target)
            }
        }
    }

    private func loopVariable(_ pattern: PatternSyntax, type: TypeRef) throws -> Variable {
        switch pattern.as(PatternSyntaxEnum.self) {
        case .identifierPattern(let node):
            let variable = Variable(name: node.identifier.text, isMutable: false, type: type, owner: currentFunction)
            scope.variables[variable.name] = variable
            return variable
        case .wildcardPattern:
            return Variable(name: "_", isMutable: false, type: type, owner: currentFunction)
        default:
            throw failure(.unsupportedSyntax, at: position(of: pattern), item: "for-in pattern \(text(of: pattern))")
        }
    }

    private func switchStatement(_ node: SwitchExprSyntax) throws -> Stmt {
        let subject = try expression(node.subject)
        if solver.isLiteralVariable(subject.type) {
            solver.applyLiteralDefaults(from: 0)
        }
        let target = JumpTarget()
        var cases: [SwitchCase] = []
        var hasDefault = false
        let before = initialization
        var outcomes: [InitializationState] = []
        try withJump(target, isLoop: false) {
            for entry in node.cases {
                guard case .switchCase(let switchCase) = entry else {
                    throw failure(.unsupportedSyntax, at: position(of: entry), item: "conditional compilation in switch")
                }
                if hasDefault {
                    throw failure(.syntaxError, at: position(of: switchCase), item: "default must be the last case")
                }
                if switchCase.statements.isEmpty {
                    throw failure(.syntaxError, at: position(of: switchCase), item: "case needs at least one statement")
                }
                initialization = before
                if containsFallthrough(switchCase) {
                    throw failure(.unsupportedSyntax, at: position(of: switchCase), item: "fallthrough")
                }
                cases.append(try withScope {
                    switch switchCase.label {
                    case .default:
                        hasDefault = true
                        return SwitchCase(
                            patterns: [.wildcard],
                            guardCondition: nil,
                            body: statements(switchCase.statements, isTopLevel: false)
                        )
                    case .case(let label):
                        return try resolveCaseLabel(label, subject: subject, body: switchCase.statements)
                    }
                })
                if let body = cases.last?.body, !alwaysExits(body) {
                    outcomes.append(initialization)
                }
            }
        }
        mergeInitialization(outcomes, fallback: before)
        if !hasDefault {
            try checkExhaustive(cases, subject: subject, at: position(of: node.switchKeyword))
        }
        return .switchOver(subject, cases, target: target)
    }

    private func containsFallthrough(_ node: SwitchCaseSyntax) -> Bool {
        node.statements.contains { item in
            if case .stmt(let statement) = item.item { return statement.is(FallThroughStmtSyntax.self) }
            return false
        }
    }

    private func resolveCaseLabel(_ label: SwitchCaseLabelSyntax, subject: Expr, body: CodeBlockItemListSyntax) throws -> SwitchCase {
        var patterns: [Pattern] = []
        var guardSyntax: ExprSyntax?
        var firstBindings: Set<String>?
        for item in label.caseItems {
            let pattern = try resolvePattern(item.pattern, type: subject.type, isBinding: false)
            patterns.append(pattern)
            let bindings = try boundNames(of: pattern, at: position(of: item))
            if let firstBindings, firstBindings != bindings {
                throw failure(.typeMismatch, at: position(of: item), item: "every pattern in a case must bind the same variables")
            }
            firstBindings = bindings
            if let clause = item.whereClause {
                if guardSyntax != nil || label.caseItems.count > 1 {
                    throw failure(.unsupportedSyntax, at: position(of: clause), item: "where clause on a multi-pattern case")
                }
                guardSyntax = clause.condition
            }
        }
        let guardCondition = try guardSyntax.map { try coerce(try expression($0, expected: .bool), to: .bool, syntax: $0) }
        return SwitchCase(patterns: patterns, guardCondition: guardCondition, body: statements(body, isTopLevel: false))
    }

    private func checkExhaustive(_ cases: [SwitchCase], subject: Expr, at position: Int32) throws {
        let unguarded = cases.filter { $0.guardCondition == nil }.flatMap(\.patterns)
        if unguarded.contains(where: isIrrefutable) { return }
        switch solver.shallow(subject.type) {
        case .enumeration(let declaration):
            var covered: Set<Int> = []
            for pattern in unguarded {
                if case .enumCase(let index, let payload) = pattern, payload.allSatisfy(isIrrefutable) {
                    covered.insert(index)
                }
            }
            let missing = declaration.cases.filter { !covered.contains($0.index) }.map(\.name)
            if !missing.isEmpty {
                throw failure(.nonExhaustiveSwitch, at: position, item: "missing cases: \(missing.joined(separator: ", "))")
            }
        case .bool:
            var seen: Set<Bool> = []
            for pattern in unguarded {
                if case .value(let value) = pattern, case .boolLiteral(let flag) = value.kind {
                    seen.insert(flag)
                }
            }
            if seen.count != 2 {
                throw failure(.nonExhaustiveSwitch, at: position, item: "switch on Bool must cover true and false")
            }
        default:
            throw failure(.nonExhaustiveSwitch, at: position, item: "switch must have a default case")
        }
    }

    private func isIrrefutable(_ pattern: Pattern) -> Bool {
        switch pattern {
        case .wildcard, .binding: true
        default: false
        }
    }

    func alwaysExits(_ body: [Stmt], countingJumps: Bool = false) -> Bool {
        guard let last = body.last else { return false }
        for statement in body.dropLast() where stmtExits(statement, countingJumps: countingJumps) {
            return true
        }
        return stmtExits(last, countingJumps: countingJumps)
    }

    private func stmtExits(_ statement: Stmt, countingJumps: Bool) -> Bool {
        switch statement {
        case .returnValue:
            return true
        case .breakTo, .continueTo:
            return countingJumps
        case .ifElse(_, let then, let otherwise):
            return alwaysExits(then, countingJumps: countingJumps) && alwaysExits(otherwise, countingJumps: countingJumps)
        case .block(let body):
            return alwaysExits(body, countingJumps: countingJumps)
        case .switchOver(_, let cases, _):
            return cases.allSatisfy { alwaysExits($0.body, countingJumps: countingJumps) }
        case .whileLoop(let conditions, let body, let target):
            guard conditions.count == 1, case .boolean(let condition) = conditions[0],
                  case .boolLiteral(true) = condition.kind else { return false }
            return !containsBreak(body, target: target)
        default:
            return false
        }
    }

    private func containsBreak(_ body: [Stmt], target: JumpTarget) -> Bool {
        body.contains { statement in
            switch statement {
            case .breakTo(let jump):
                return jump === target
            case .ifElse(_, let then, let otherwise):
                return containsBreak(then, target: target) || containsBreak(otherwise, target: target)
            case .block(let inner):
                return containsBreak(inner, target: target)
            case .switchOver(_, let cases, _):
                return cases.contains { containsBreak($0.body, target: target) }
            case .whileLoop(_, let inner, _), .repeatWhile(let inner, _, _), .forArray(_, _, let inner, _),
                 .optionalChained(_, _, let inner):
                return containsBreak(inner, target: target)
            case .forRange(_, _, _, _, let inner, _, _):
                return containsBreak(inner, target: target)
            default:
                return false
            }
        }
    }
}

let compoundOperators: [String: ArithmeticOperator] = [
    "+=": .add, "-=": .subtract, "*=": .multiply, "/=": .divide, "%=": .remainder,
]
