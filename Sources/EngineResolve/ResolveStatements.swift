import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func statements(_ syntax: CodeBlockItemListSyntax, isTopLevel: Bool) -> [Stmt] {
        var resolved: [Stmt] = []
        var defers: [(index: Int, body: [Stmt], position: Int32)] = []
        var laterThrows: [Syntax?]?
        resolved.reserveCapacity(syntax.count)
        let items = Array(syntax)
        var consumedByDeclaration: Int?
        for (offset, item) in items.enumerated() {
            if consumedByDeclaration == offset { continue }
            let start = solver.variableCount
            let checkMark = deferredChecks.count
            if isTopLevel {
                speculationBudget = maximumSpeculationsPerUnit
            }
            statementNesting += 1
            do {
                if case .stmt(let node) = item.item, let deferred = node.as(DeferStmtSyntax.self) {
                    try countDefer(at: position(of: deferred))
                    if laterThrows == nil { laterThrows = escapingThrowsAfterEachStatement(syntax) }
                    let body = try deferBody(deferred, laterThrow: laterThrows?[offset + 1] ?? nil, isTopLevel: isTopLevel)
                    defers.append((resolved.count, body, position(of: deferred)))
                    deferredStatementBodies.append(body)
                } else if offset + 1 < items.count, let declaration = deferredDeclaration(item, assignedBy: items[offset + 1]) {
                    consumedByDeclaration = offset + 1
                    try resolveDeferredInitialization(declaration, assignedBy: items[offset + 1], into: &resolved)
                } else {
                    try statement(item, isTopLevel: isTopLevel, into: &resolved)
                }
            } catch {
                deferredChecks.removeSubrange(min(checkMark, deferredChecks.count)...)
            }
            statementNesting -= 1
            finishStatement(typeVariablesFrom: start)
        }
        for deferred in defers.reversed() {
            let rest = Array(resolved[deferred.index...])
            guard chargeDeferredCopies(deferred.body, around: rest, at: deferred.position) else { break }
            resolved = Array(resolved[..<deferred.index]) + running(deferred.body, around: rest)
        }
        return resolved
    }

    private func statement(_ item: CodeBlockItemSyntax, isTopLevel: Bool, into resolved: inout [Stmt]) throws {
        switch item.item {
        case .decl(let declaration):
            try declarationStatement(declaration, isTopLevel: isTopLevel, into: &resolved)
        case .stmt(let statement):
            if isTopLevel, currentFile.isLibrary {
                throw failure(.unsupportedSyntax, at: position(of: statement), item: "top-level statement in a library file", alternative: "move executable code into a function or into the entry file")
            }
            resolved.append(try controlStatement(statement))
        case .expr(let value):
            if isTopLevel, currentFile.isLibrary {
                if let macro = value.as(MacroExpansionExprSyntax.self), macro.macroName.text == "Preview" {
                    return
                }
                throw failure(.unsupportedSyntax, at: position(of: value), item: "top-level expression in a library file", alternative: "move executable code into a function or into the entry file")
            }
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
                throw failure(.unsupportedSyntax, at: position(of: node), item: "struct declared inside a function or closure", alternative: "declare it at the top level or inside a type")
            }
        case .enumDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "enum declared inside a function or closure", alternative: "declare it at the top level or inside a type")
            }
        case .classDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "class declared inside a function or closure", alternative: "declare it at the top level")
            }
        case .protocolDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "protocol declared inside a function or closure", alternative: "declare it at the top level")
            }
        case .actorDecl(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "actor declaration", alternative: concurrencyAlternative)
        case .extensionDecl(let node):
            if !isTopLevel {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "nested extension declaration")
            }
        case .importDecl(let node):
            let module = text(of: node.path)
            let isImportableModule = ["SwiftUI", chartsModule, capabilityModuleName].contains(module) || isPackageModuleImport(module)
            let isPlainFrameworkImport = isTopLevel && isImportableModule
                && node.importKindSpecifier == nil && node.attributes.isEmpty && node.modifiers.isEmpty
            if isPlainFrameworkImport { return }
            if module == currentModule {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "import \(module) in a file of module \(module)", alternative: "remove the import")
            }
            throw failure(.unsupportedSyntax, at: position(of: node), item: "import \(module)", alternative: importAlternatives[module])
        case .macroExpansionDecl(let node):
            if isTopLevel, currentFile.isLibrary, node.macroName.text == "Preview" {
                return
            }
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "declaration \(syntax.kind)")
        default:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "declaration \(syntax.kind)")
        }
    }

    func variableDeclaration(_ node: VariableDeclSyntax, into resolved: inout [Stmt]) throws {
        let isBindable = isBindableAttribute(node.attributes)
        if !node.attributes.isEmpty, !isBindable {
            throw failure(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
        }
        let isTopLevelScope = scope === mainScope || scope === currentFileScope
        var isPrivateTopLevel = false
        for modifier in node.modifiers {
            let name = modifier.name.text
            if isTopLevelScope, modifier.detail == nil, ["private", "fileprivate", "internal", "public"].contains(name) {
                if name == "private" || name == "fileprivate" {
                    isPrivateTopLevel = true
                }
                continue
            }
            let isAsyncLet = name == "async"
            throw failure(
                .unsupportedSyntax,
                at: position(of: modifier),
                item: isAsyncLet ? "async let" : "modifier '\(name)'",
                alternative: isAsyncLet ? "await each call in turn, as in let first = await load(1)" : nil
            )
        }
        let targetScope = isTopLevelScope ? (isPrivateTopLevel ? currentFileScope : mainScope) : scope
        let previousScope = scope
        scope = targetScope
        defer { scope = previousScope }
        let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var) && !isBindable
        for binding in node.bindings {
            let start = solver.variableCount
            let at = position(of: binding)
            let name: String
            switch binding.pattern.as(PatternSyntaxEnum.self) {
            case .identifierPattern(let pattern):
                name = pattern.identifier.text
            case .wildcardPattern:
                name = "_"
            case .tuplePattern(let pattern):
                guard binding.typeAnnotation == nil, binding.accessorBlock == nil, let initializer = binding.initializer?.value else {
                    throw failure(.unsupportedType, at: position(of: pattern), item: "tuple pattern \(text(of: pattern))")
                }
                try tupleDeclaration(pattern, initializer: initializer, isMutable: isMutable, into: &resolved)
                finishStatement(typeVariablesFrom: start)
                continue
            default:
                throw failure(.unsupportedSyntax, at: at, item: "pattern \(text(of: binding.pattern))")
            }
            if binding.accessorBlock != nil {
                poison(name, isMutable: isMutable, at: at)
                if let rejection = observedPropertyRejection(binding, kind: currentFunction === main ? "global variable" : "local variable") {
                    throw failure(.unsupportedSyntax, at: at, item: rejection.item, alternative: rejection.alternative)
                }
                throw failure(.unsupportedSyntax, at: at, item: "computed local variable")
            }
            guard let initializer = binding.initializer?.value else {
                poison(name, isMutable: isMutable, at: at)
                throw failure(
                    .unsupportedSyntax,
                    at: at,
                    item: "declaration of '\(name)' without an initial value",
                    alternative: "give it an initial value, or declare it with its type right before an if with an else or a switch that assigns it once at the top of every branch"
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
                try rejectEscapingNonEscapingParameter(value, at: position(of: initializer), into: "a variable")
                if solver.shallow(value.type) == .view {
                    throw failure(.unsupportedSyntax, at: at, item: "view \(name) stored in a local", alternative: "place the view directly where it is used")
                }
                deferredChecks.append(.inferred(value.type, item: "'\(name)'", position: at))
                let variable = Variable(name: name, isMutable: isMutable, type: value.type, owner: currentFunction)
                recordFreshCoder(variable, value: value)
                if isBindable {
                    try requireBindableType(value.type, of: name, at: at)
                    bindableLocals.insert(ObjectIdentifier(variable))
                }
                declare(variable, at: at)
                resolved.append(.declare(variable, value))
                finishStatement(typeVariablesFrom: start)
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
        if !node.modifiers.isEmpty || !node.attributes.isEmpty || node.signature.effectSpecifiers != nil {
            throw failure(.unsupportedSyntax, at: at, item: "local function with modifiers, attributes or effects")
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

    func expressionStatement(_ value: ExprSyntax) throws -> Stmt {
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
        if operatorName == "=", case .leaf(let leaf) = target, let name = leaf.as(DeclReferenceExprSyntax.self)?.baseName.text,
           let pending = deferredInitializations[name] {
            return try initialAssignment(of: pending, value: value, at: at)
        }
        let root: ExprSyntax? = if case .leaf(let leaf) = target { leaf } else { nil }
        let context = OptionalChainContext(root: root)
        chain = context
        coderLocalsUsedBeforeTarget = usedCoderLocals
        resolvingAssignmentTarget = true
        let savedSettingTarget = coderSettingTarget
        coderSettingTarget = operatorName == "=" ? root?.as(MemberAccessExprSyntax.self).map { position(of: $0.declName) } : nil
        let resolvedTarget = Result { try resolveFolded(target, expected: nil) }
        coderSettingTarget = savedSettingTarget
        resolvingAssignmentTarget = false
        chain = nil
        let place = try resolvedTarget.get()
        if context.links.isEmpty, let write = try dictionaryWrite(place, operatorName: operatorName, value: value, at: at) {
            return write
        }
        if context.links.isEmpty, let write = try decoderStrategyWrite(place, operatorName: operatorName, value: value, at: at) ?? encoderStrategyWrite(place, operatorName: operatorName, value: value, at: at) {
            return write
        }
        try checkComponentsSchemeWrite(place, operatorName: operatorName, value: value, at: at)
        if let write = try setterAssignment(operatorName, place: place, value: value, hasOptionalLinks: !context.links.isEmpty, at: at) {
            return write
        }
        try requireMutable(place, at: at, item: text(of: target), allowsInitializerWrite: operatorName == "=")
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
        guard currentFunction.selfVariable === selfVariable else {
            throw failure(.unsupportedSyntax, at: at, item: "self.init inside a closure")
        }
        isResolvingDelegatingInitializer = true
        defer { isResolvingDelegatingInitializer = false }
        let value = try structInitializerCall(structure, node, at: at)
        currentFunction.delegatesInitialization = true
        let target = Expr(.variable(selfVariable), type: selfVariable.type, position: at)
        return .delegateInitialization(target: target, value: value, position: at)
    }

    func storeStatement(_ operatorName: String, place: Expr, value: FoldedExpr, at: Int32) throws -> Stmt {
        if operatorName == "=" {
            let source = try resolveFolded(value, expected: place.type)
            let converted = try coerceResolved(source, to: place.type, at: value.position(using: self))
            try rejectEscapingNonEscapingParameter(converted, at: value.position(using: self), into: "a stored value")
            return .assign(target: place, value: converted, position: at)
        }
        let operand = try compoundOperand(operatorName, placeType: place.type, value: value, at: at)
        return try compoundStatement(operatorName, place: place, operand: operand, checkedOperand: operand, at: at)
    }

    func compoundOperand(_ operatorName: String, placeType: TypeRef, value: FoldedExpr, at: Int32) throws -> Expr {
        guard compoundOperators[operatorName] != nil else {
            throw failure(.unsupportedSyntax, at: at, item: "operator \(operatorName)")
        }
        if solver.shallow(placeType) == .date {
            return try resolveFolded(value, expected: .double)
        }
        if operatorName == "+=", solver.shallow(placeType) == .substring {
            let source = try resolveFolded(value, expected: placeType)
            if solver.shallow(source.type) == .string { return source }
            return try coerceResolved(source, to: placeType, at: value.position(using: self))
        }
        let source = try resolveFolded(value, expected: placeType)
        return try coerceResolved(source, to: placeType, at: value.position(using: self))
    }

    func compoundStatement(_ operatorName: String, place: Expr, operand: Expr, checkedOperand: Expr, at: Int32) throws -> Stmt {
        guard let arithmetic = compoundOperators[operatorName] else {
            throw failure(.unsupportedSyntax, at: at, item: "operator \(operatorName)")
        }
        if solver.shallow(place.type) == .date {
            return .assign(target: place, value: try dateArithmetic(String(operatorName.dropLast()), left: place, right: operand, at: at), position: at)
        }
        let name = String(operatorName.dropLast())
        deferredChecks.append(.arithmetic(place.type, operatorName: name, position: at))
        deferredChecks.append(.constantArithmetic(arithmetic, place, checkedOperand, position: at))
        if arithmetic == .remainder, !solver.unify(place.type, .int) {
            throw failure(.typeMismatch, at: at, item: "'%=' requires Int")
        }
        return .compoundAssign(arithmetic, target: place, value: operand, position: at)
    }

    func requireMutable(_ place: Expr, at position: Int32, item: String, allowsInitializerWrite: Bool = false) throws {
        switch place.kind {
        case .variable(let variable):
            if let base = chainBases[ObjectIdentifier(variable)] {
                try requireMutable(base, at: position, item: item)
                return
            }
            guard variable.isMutable else {
                throw failure(.immutableAssignment, at: position, item: "'\(variable.name)' is immutable")
            }
            try rejectViewBuilderVariableChange(variable, at: position)
            recordCapturedMutation(of: variable)
        case .field(let base, let index):
            if case .structure(let structure) = solver.shallow(base.type) {
                try rejectComponentsSchemeMutation(structure, field: index, isPlainAssignment: allowsInitializerWrite, at: position)
                let field = structure.fields[index]
                let isInitializerWrite: Bool
                if case .variable(let variable) = base.kind, variable === initializerSelf {
                    isInitializerWrite = allowsInitializerWrite
                } else {
                    isInitializerWrite = false
                }
                if !field.isMutable && !isInitializerWrite {
                    throw failure(.immutableAssignment, at: position, item: "'\(field.name)' is a let constant")
                }
            }
            try requireMutable(base, at: position, item: item)
        case .subscriptGet(let base, _), .forceUnwrap(let base):
            try requireMutable(base, at: position, item: item)
        case .stateValue, .bindingValue:
            break
        default:
            try rejectChangeThroughSetter(place, at: position)
            if dictionaryReads[ObjectIdentifier(place)] != nil {
                throw failure(
                    .unsupportedSyntax,
                    at: position,
                    item: "changing a dictionary value through its optional",
                    alternative: "write dict[key, default: value] to change it in place, or assign dict[key] = value"
                )
            }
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
        case .throwStmt(let node):
            return try throwStatement(node)
        case .doStmt(let node):
            return try doStatement(node)
        case .labeledStmt(let node):
            if jumps.contains(where: { $0.label == node.label.text }) {
                throw failure(.ambiguous, at: position(of: node), item: "label '\(node.label.text)' is already in use")
            }
            pendingLabel = node.label.text
            defer { pendingLabel = nil }
            return try controlStatement(node.statement)
        case .deferStmt:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "defer here", alternative: deferAlternative)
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
            return .returnValue(nil, position: at)
        }
        if let value = node.expression, let view = try plainViewReturnValue(value) {
            return .returnValue(view, position: at)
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
        try list.flatMap { element -> [Condition] in
            switch element.condition {
            case .expression(let value):
                return [.boolean(try coerce(try expression(value, expected: .bool), to: .bool, syntax: value))]
            case .optionalBinding(let binding):
                if let names = tupleBindingNames(binding.pattern) {
                    return try optionalTupleBinding(binding, names)
                }
                return [try optionalBinding(binding)]
            case .matchingPattern(let matching):
                return [try patternCondition(matching)]
            default:
                throw failure(.unsupportedSyntax, at: position(of: element), item: "condition \(text(of: element))", alternative: "use if let or a Bool condition")
            }
        }
    }

    private func patternCondition(_ node: MatchingPatternConditionSyntax) throws -> Condition {
        let at = position(of: node)
        if let annotation = node.typeAnnotation {
            throw failure(.unsupportedSyntax, at: position(of: annotation), item: "type annotation in a case pattern", alternative: "drop the annotation")
        }
        let subject = try expression(node.initializer.value)
        if solver.isLiteralVariable(subject.type) {
            solver.applyLiteralDefaults(from: 0)
        }
        let (pattern, bindings) = try resolveCasePattern(node.pattern, type: subject.type)
        _ = try boundNames(of: pattern, at: at)
        scope.variables.merge(bindings) { _, new in new }
        return .pattern(pattern, subject)
    }

    private func tupleBindingNames(_ pattern: PatternSyntax) -> [String?]? {
        if let tuple = pattern.as(TuplePatternSyntax.self) {
            return tuple.elements.map { element -> String? in
                if element.label != nil { return nil }
                if let identifier = element.pattern.as(IdentifierPatternSyntax.self) { return identifier.identifier.text }
                if element.pattern.is(WildcardPatternSyntax.self) { return "_" }
                return nil
            }
        }
        guard let tuple = pattern.as(ExpressionPatternSyntax.self)?.expression.as(TupleExprSyntax.self) else { return nil }
        return tuple.elements.map { element -> String? in
            if element.label != nil { return nil }
            if let reference = element.expression.as(DeclReferenceExprSyntax.self) { return reference.baseName.text }
            if element.expression.is(DiscardAssignmentExprSyntax.self) { return "_" }
            if let inner = element.expression.as(PatternExprSyntax.self)?.pattern {
                if let identifier = inner.as(IdentifierPatternSyntax.self) { return identifier.identifier.text }
                if inner.is(WildcardPatternSyntax.self) { return "_" }
            }
            return nil
        }
    }

    private func optionalTupleBinding(_ node: OptionalBindingConditionSyntax, _ names: [String?]) throws -> [Condition] {
        let at = position(of: node)
        let pattern = node.pattern
        guard names.count == 2, names.allSatisfy({ $0 != nil }), node.typeAnnotation == nil, let initializer = node.initializer?.value else {
            throw failure(.unsupportedSyntax, at: at, item: "pattern \(text(of: node.pattern))", alternative: "write if let (data, response) = try? await URLSession.shared.data(from: url)")
        }
        let value = try expression(initializer)
        guard case .optional(let wrapped) = solver.shallow(value.type), isFetchResult(wrapped), case .structure(let structure) = solver.shallow(wrapped) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: at, item: "tuple pattern \(text(of: pattern)) on \(solver.describe(value.type))", alternative: "the engine destructures only the result of URLSession.shared.data(from:) and data(for:)")
        }
        let boundNames = names.compactMap { $0 }.filter { $0 != "_" }
        if let repeated = boundNames.enumerated().first(where: { boundNames[..<$0.offset].contains($0.element) })?.element {
            throw failure(.ambiguous, at: at, item: "invalid redeclaration of '\(repeated)'")
        }
        let isMutable = node.bindingSpecifier.tokenKind == .keyword(.var)
        let hidden = Variable(name: "", isMutable: false, type: wrapped, owner: currentFunction)
        var resolved: [Condition] = [.optionalBinding(hidden, value)]
        for (index, name) in names.enumerated() {
            guard let name, name != "_" else { continue }
            let field = structure.fields[index]
            let variable = Variable(name: name, isMutable: isMutable, type: field.type, owner: currentFunction)
            scope.variables[name] = variable
            resolved.append(.pattern(.binding(variable), Expr(.field(Expr(.variable(hidden), type: wrapped, position: at), index), type: field.type, position: at)))
        }
        return resolved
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
        let start = solver.variableCount
        if let initializer = node.initializer?.value {
            value = try expression(initializer)
        } else {
            value = try reference(to: name, at: at)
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
        solver.applyLiteralDefaults(from: start)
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
            let then = block(node.body)
            return .ifElse(resolved, then: then, otherwise: try elseBody(node))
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

    func outerScoped<T>(_ body: () throws -> T) rethrows -> T {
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
        let otherwise = block(node.body)
        restore(hidden)
        if !alwaysExits(otherwise, countingJumps: true) {
            throw failure(.missingReturn, at: position(of: node.body), item: "guard body must not fall through")
        }
        return .guardElse(resolved, otherwise: otherwise)
    }

    private func hiddenBindings(of resolved: [Condition]) -> [(String, Variable)] {
        var hidden: [(String, Variable)] = []
        for condition in resolved {
            for variable in condition.boundVariables {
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
                return .whileLoop(resolved, body: block(node.body), target: target)
            }
        }
    }

    private func repeatStatement(_ node: RepeatStmtSyntax) throws -> Stmt {
        let target = JumpTarget()
        return try withJump(target, isLoop: true) {
            let body = block(node.body)
            let condition = try coerce(try expression(node.condition, expected: .bool), to: .bool, syntax: node.condition)
            return .repeatWhile(body: body, condition: condition, target: target)
        }
    }

    private func forStatement(_ node: ForStmtSyntax) throws -> Stmt {
        let at = position(of: node)
        if node.caseKeyword != nil || node.awaitKeyword != nil || node.tryKeyword != nil {
            throw failure(.unsupportedSyntax, at: at, item: "for-in clause in \(text(of: node.sequence))")
        }
        if let annotation = node.typeAnnotation {
            throw failure(.unsupportedSyntax, at: at, item: "type annotation \(text(of: annotation.type)) on a for-in variable", alternative: "give the array that type")
        }
        let target = JumpTarget()
        if let stride = try strideArguments(node.sequence) {
            return try withJump(target, isLoop: true) {
                try withScope {
                    let variable = try loopVariable(node.pattern, type: .int)
                    let body = try filteredBody(node)
                    return strideLoop(stride, variable: variable, body: body, target: target, at: at)
                }
            }
        }
        if let range = try rangeBounds(node.sequence) {
            let lower = try coerceResolved(range.lower, to: .int, at: at)
            let upper = try coerceResolved(range.upper, to: .int, at: at)
            return try withJump(target, isLoop: true) {
                try withScope {
                    let variable = try loopVariable(node.pattern, type: .int)
                    let body = try filteredBody(node)
                    return .forRange(variable, lower: lower, upper: upper, inclusive: range.inclusive, body: body, target: target, position: at)
                }
            }
        }
        let iterated = try expression(node.sequence)
        if case .range(let closed) = solver.shallow(iterated.type) {
            return try storedRangeLoop(node, iterated, closed: closed, target: target)
        }
        let sequence = (iterableArray(iterated)?.array).map { enumeratedPairs($0)?.pairs ?? $0 } ?? enumeratedPairs(iterated)?.pairs ?? iterated
        guard case .array(let element) = solver.shallow(sequence.type) else {
            if solver.isPoisoned(sequence.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: position(of: node.sequence), item: "for-in over \(solver.describe(sequence.type))")
        }
        return try withJump(target, isLoop: true) {
            try withScope {
                let variable = try loopVariable(node.pattern, type: element)
                let body = try filteredBody(node)
                return .forArray(variable, array: sequence, body: body, target: target)
            }
        }
    }

    private func storedRangeLoop(_ node: ForStmtSyntax, _ range: Expr, closed: Bool, target: JumpTarget) throws -> Stmt {
        let at = position(of: node)
        let stored = Variable(name: "$range", isMutable: false, type: range.type, owner: currentFunction)
        let read = Expr(.variable(stored), type: range.type, position: at)
        let lower = library(.rangeLowerBound, [read], .int, at: at)
        let upper = library(.rangeUpperBound, [read], .int, at: at)
        return try withJump(target, isLoop: true) {
            try withScope {
                let variable = try loopVariable(node.pattern, type: .int)
                let body = try filteredBody(node)
                return .block([
                    .declare(stored, range),
                    .forRange(variable, lower: lower, upper: upper, inclusive: closed, body: body, target: target, position: at),
                ])
            }
        }
    }

    private func filteredBody(_ node: ForStmtSyntax) throws -> [Stmt] {
        guard let clause = node.whereClause else { return block(node.body) }
        let condition = try coerce(try expression(clause.condition, expected: .bool), to: .bool, syntax: clause.condition)
        return [.ifElse([.boolean(condition)], then: block(node.body), otherwise: [])]
    }

    private func loopVariable(_ pattern: PatternSyntax, type: TypeRef) throws -> Variable {
        switch pattern.as(PatternSyntaxEnum.self) {
        case .identifierPattern(let node):
            let variable = Variable(name: node.identifier.text, isMutable: false, type: type, owner: currentFunction)
            scope.variables[variable.name] = variable
            return variable
        case .wildcardPattern:
            return Variable(name: "_", isMutable: false, type: type, owner: currentFunction)
        case .tuplePattern(let node) where isPair(type) && node.elements.count == 2 && node.elements.allSatisfy({ $0.label == nil }):
            let names = try node.elements.map { element -> String? in
                if element.pattern.is(WildcardPatternSyntax.self) { return nil }
                guard let identifier = element.pattern.as(IdentifierPatternSyntax.self) else {
                    throw failure(.unsupportedSyntax, at: position(of: pattern), item: "for-in pattern \(text(of: pattern))")
                }
                return identifier.identifier.text
            }
            let pair = Variable(name: "$pair", isMutable: false, type: type, owner: currentFunction)
            try bindPairAliases(names, to: pair, in: scope, at: position(of: pattern))
            return pair
        default:
            throw failure(.unsupportedSyntax, at: position(of: pattern), item: "for-in pattern \(text(of: pattern))")
        }
    }

    private func switchStatement(_ node: SwitchExprSyntax) throws -> Stmt {
        try switchOver(node) { body, _ in statements(body, isTopLevel: false) }
    }

    func switchOver(_ node: SwitchExprSyntax, caseBody: (CodeBlockItemListSyntax, Int) throws -> [Stmt]) throws -> Stmt {
        let subject = try expression(node.subject)
        if solver.isLiteralVariable(subject.type) {
            solver.applyLiteralDefaults(from: 0)
        }
        let target = JumpTarget()
        var cases: [SwitchCase] = []
        var hasDefault = false
        try withJump(target, isLoop: false) {
            for entry in node.cases {
                guard case .switchCase(let switchCase) = entry else {
                    throw failure(.unsupportedSyntax, at: position(of: entry), item: "conditional compilation in switch")
                }
                if hasDefault {
                    throw failure(.syntaxError, at: position(of: switchCase), item: "default must be the last case")
                }
                if let attribute = switchCase.attribute {
                    throw failure(.unsupportedSyntax, at: position(of: attribute), item: "attribute \(text(of: attribute)) on a case", alternative: "write default")
                }
                if switchCase.statements.isEmpty {
                    throw failure(.syntaxError, at: position(of: switchCase), item: "case needs at least one statement")
                }
                if containsFallthrough(switchCase) {
                    throw failure(.unsupportedSyntax, at: position(of: switchCase), item: "fallthrough")
                }
                let index = cases.count
                cases.append(try withScope {
                    switch switchCase.label {
                    case .default:
                        hasDefault = true
                        return SwitchCase(
                            patterns: [.wildcard],
                            guardCondition: nil,
                            body: try caseBody(switchCase.statements, index)
                        )
                    case .case(let label):
                        let (patterns, guardCondition) = try resolveCaseLabel(label, subject: subject)
                        return SwitchCase(patterns: patterns, guardCondition: guardCondition, body: try caseBody(switchCase.statements, index))
                    }
                })
            }
        }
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

    private func resolveCaseLabel(_ label: SwitchCaseLabelSyntax, subject: Expr) throws -> ([Pattern], Expr?) {
        var patterns: [Pattern] = []
        var guardSyntax: ExprSyntax?
        var firstBindings: Set<String>?
        var shared: [String: Variable] = [:]
        for item in label.caseItems {
            let (pattern, itemBindings) = try resolveCasePattern(item.pattern, type: subject.type, sharing: shared)
            shared.merge(itemBindings) { _, new in new }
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
        scope.variables.merge(shared) { _, new in new }
        let guardCondition = try guardSyntax.map { try coerce(try expression($0, expected: .bool), to: .bool, syntax: $0) }
        return (patterns, guardCondition)
    }

    private func checkExhaustive(_ cases: [SwitchCase], subject: Expr, at position: Int32) throws {
        let unguarded = cases.filter { $0.guardCondition == nil }.flatMap(\.patterns)
        if unguarded.contains(where: isIrrefutable) { return }
        var budget = exhaustivenessBudget
        let rows = unguarded.map { [$0] }
        guard let constructors = patternConstructors(of: subject.type) else {
            throw failure(.nonExhaustiveSwitch, at: position, item: "switch must have a default case")
        }
        let missing = constructors.filter { constructor in
            !covers(specialize(rows, by: constructor), constructor.fields, budget: &budget)
        }
        if budget <= 0 {
            throw failure(.nonExhaustiveSwitch, at: position, item: "switch whose patterns are too many to check", alternative: "add a default case")
        }
        if missing.isEmpty { return }
        if solver.shallow(subject.type) == .bool {
            throw failure(.nonExhaustiveSwitch, at: position, item: "switch on Bool must cover true and false")
        }
        throw failure(.nonExhaustiveSwitch, at: position, item: "missing cases: \(missing.map(\.name).joined(separator: ", "))")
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
        case .returnValue, .throwError:
            return true
        case .doCatch(let body, let dispatch):
            guard alwaysExits(body, countingJumps: countingJumps) else { return false }
            guard case .switchOver(_, let cases, _)? = dispatch.last else { return false }
            return cases.allSatisfy { alwaysExits($0.body, countingJumps: countingJumps) }
        case .breakTo, .continueTo:
            return countingJumps
        case .ifElse(let conditions, let then, let otherwise):
            switch conditions.literalValue {
            case true?: return alwaysExits(then, countingJumps: countingJumps)
            case false?: return alwaysExits(otherwise, countingJumps: countingJumps)
            case nil: return alwaysExits(then, countingJumps: countingJumps) && alwaysExits(otherwise, countingJumps: countingJumps)
            }
        case .block(let body):
            return alwaysExits(body, countingJumps: countingJumps)
        case .switchOver(_, let cases, _):
            return cases.allSatisfy { alwaysExits($0.body, countingJumps: countingJumps) }
        case .whileLoop(let conditions, let body, let target):
            return conditions.literalValue == true && !containsBreak(body, target: target)
        case .repeatWhile(let body, let condition, let target):
            return alwaysExits(body, countingJumps: false) || (condition.literalValue == true && !containsBreak(body, target: target))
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
            case .doCatch(let inner, let dispatch):
                return containsBreak(inner, target: target) || containsBreak(dispatch, target: target)
            default:
                return false
            }
        }
    }
}

let compoundOperators: [String: ArithmeticOperator] = [
    "+=": .add, "-=": .subtract, "*=": .multiply, "/=": .divide, "%=": .remainder,
]

extension Resolver {
    func branchValue(of item: CodeBlockItemSyntax) -> ExprSyntax? {
        switch item.item {
        case .expr(let value):
            return isAssignment(value) ? nil : value
        case .stmt(let statement):
            return statement.as(ExpressionStmtSyntax.self)?.expression
        default:
            return nil
        }
    }

    func singleBranchValue(_ items: CodeBlockItemListSyntax) -> ExprSyntax? {
        guard items.count == 1, let item = items.first else { return nil }
        return branchValue(of: item)
    }

    func isValueForm(_ syntax: ExprSyntax) -> Bool {
        if let node = syntax.as(IfExprSyntax.self) {
            guard let then = singleBranchValue(node.body.statements), isBranchValue(then) else { return false }
            switch node.elseBody {
            case .ifExpr(let nested): return isValueForm(ExprSyntax(nested))
            case .codeBlock(let block): return singleBranchValue(block.statements).map(isBranchValue) == true
            case nil: return false
            }
        }
        if let node = syntax.as(SwitchExprSyntax.self) {
            return node.cases.allSatisfy { entry in
                guard case .switchCase(let switchCase) = entry, let value = singleBranchValue(switchCase.statements) else { return false }
                return isBranchValue(value)
            }
        }
        return false
    }

    private func isBranchValue(_ value: ExprSyntax) -> Bool {
        if value.is(IfExprSyntax.self) || value.is(SwitchExprSyntax.self) { return isValueForm(value) }
        return true
    }

    func isValuePosition(_ syntax: ExprSyntax) -> Bool {
        guard let parent = syntax.parent else { return false }
        if parent.is(ReturnStmtSyntax.self) || parent.is(CodeBlockItemSyntax.self) || parent.is(ExpressionStmtSyntax.self) {
            return true
        }
        if parent.is(InitializerClauseSyntax.self), parent.parent?.is(PatternBindingSyntax.self) == true {
            return true
        }
        if let list = parent.as(ExprListSyntax.self), let sequence = list.parent?.as(SequenceExprSyntax.self), list.count == 3,
           Array(list)[1].is(AssignmentExprSyntax.self), Array(list)[2].id == syntax.id {
            return sequence.parent?.is(CodeBlockItemSyntax.self) == true || sequence.parent?.is(ExpressionStmtSyntax.self) == true
        }
        return false
    }

    func branchingValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: syntax)
        let keyword = syntax.is(IfExprSyntax.self) ? "if" : "switch"
        guard isValuePosition(syntax) else {
            throw failure(.unsupportedSyntax, at: at, item: "\(keyword) expression inside another expression", alternative: "assign it to a variable first")
        }
        guard isValueForm(syntax) else {
            let item = syntax.as(IfExprSyntax.self).map { $0.elseBody == nil } == true
                ? "if expression without an else branch"
                : "\(keyword) expression whose branches are not single expressions"
            throw failure(.unsupportedSyntax, at: at, item: item, alternative: "write each branch as one expression, or use statements")
        }
        let result = Variable(name: "", isMutable: true, type: expected ?? solver.fresh(), owner: currentFunction)
        let hasContext = expected.map { type in
            if case .variable = solver.shallow(type) { return false }
            return true
        } == true
        var isFirstBranch = true
        let assign: (ExprSyntax) throws -> [Stmt] = { [unowned self] value in
            let target = Expr(.variable(result), type: result.type, position: at)
            if hasContext {
                let resolved = try coerce(try expression(value, expected: result.type), to: result.type, syntax: value)
                return [.assign(target: target, value: resolved, position: at)]
            }
            let start = solver.variableCount
            let resolved = try expression(value, expected: nil)
            solver.applyLiteralDefaults(from: start)
            let earlier = solver.describe(result.type)
            guard solver.unify(result.type, resolved.type) else {
                if solver.isPoisoned(resolved.type) || solver.isPoisoned(result.type) { throw ResolveAbort() }
                throw failure(
                    .typeMismatch,
                    at: position(of: value),
                    item: "branches of the \(keyword) expression have mismatching types \(earlier) and \(solver.describe(resolved.type))",
                    alternative: isFirstBranch ? nil : "give the value a type annotation"
                )
            }
            isFirstBranch = false
            return [.assign(target: target, value: resolved, position: at)]
        }
        let statement: Stmt
        if let node = syntax.as(IfExprSyntax.self) {
            statement = try ifValue(node, assign: assign)
        } else if let node = syntax.as(SwitchExprSyntax.self) {
            statement = try switchOver(node) { body, _ in
                guard let value = singleBranchValue(body) else { return [] }
                return try assign(value)
            }
        } else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax))")
        }
        return Expr(.viewStatements([statement], result: result), type: result.type, position: at)
    }

    private func ifValue(_ node: IfExprSyntax, assign: (ExprSyntax) throws -> [Stmt]) throws -> Stmt {
        try withScope {
            let resolved = try conditions(node.conditions)
            let then = try singleBranchValue(node.body.statements).map(assign) ?? []
            let otherwise: [Stmt] = try outerScoped {
                switch node.elseBody {
                case .ifExpr(let nested): [try ifValue(nested, assign: assign)]
                case .codeBlock(let block): try singleBranchValue(block.statements).map(assign) ?? []
                case nil: []
                }
            }
            return .ifElse(resolved, then: then, otherwise: otherwise)
        }
    }
}
