import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func resolveViewBody(of function: FunctionDecl, statementsOf syntax: CodeBlockItemListSyntax, scope functionScope: Scope, isBuilder: Bool) {
        viewBodyFunctions.insert(ObjectIdentifier(function))
        withFunctionContext(function, scope: functionScope) {
            if hasTopLevelReturn(syntax) {
                function.body = plainViewBody(syntax, of: function)
                return
            }
            let start = solver.variableCount
            let diagnosticCount = diagnostics.count
            defer { finishStatement(typeVariablesFrom: start) }
            do {
                let root = isBuilder ? try builderRoot(syntax, of: function) : try singleViewExpression(syntax, at: function.position)
                function.body = [.returnValue(root, position: function.position)]
            } catch {
                noteAbort(since: diagnosticCount, at: function.position)
                function.body = []
            }
        }
    }

    private func singleViewExpression(_ syntax: CodeBlockItemListSyntax, at: Int32) throws -> Expr {
        guard let item = syntax.first else {
            throw failure(.unsupportedSyntax, at: at, item: "empty view helper", alternative: "return one view")
        }
        guard syntax.count == 1 else {
            throw failure(.unsupportedSyntax, at: position(of: item), item: "view helper with several statements and no return", alternative: "mark it @ViewBuilder, or end it with return of one view")
        }
        var expression: ExprSyntax?
        if case .expr(let value) = item.item {
            expression = value
        } else if case .stmt(let statement) = item.item {
            expression = statement.as(ExpressionStmtSyntax.self)?.expression
        }
        guard let expression else {
            throw failure(.unsupportedSyntax, at: position(of: item), item: "view helper that is not a single view expression", alternative: "mark it @ViewBuilder")
        }
        return try singleViewValue(expression)
    }

    private func builderRoot(_ syntax: CodeBlockItemListSyntax, of function: FunctionDecl) throws -> Expr {
        let roots = syntax.filter { !isBuilderDeclaration($0) }.count
        guard roots > 0 else {
            throw failure(.unsupportedSyntax, at: function.position, item: "\(function.name) without a view", alternative: "add a view, or EmptyView()")
        }
        if roots == 1, hasBuilderDeclarations(syntax) {
            return try rootWithDeclarations(syntax, name: function.name, at: function.position)
        }
        let views = try viewBuilderChildren(syntax)
        if roots == 1, views.count == 1, let root = views.first {
            return root
        }
        return groupedChildren(views, at: function.position)
    }

    private func isBuilderDeclaration(_ item: CodeBlockItemSyntax) -> Bool {
        if case .decl(let declaration) = item.item { return declaration.is(VariableDeclSyntax.self) }
        return false
    }

    func viewHelperCall(_ syntax: ExprSyntax) throws -> Expr? {
        let wasReading = isReadingViewHelper
        isReadingViewHelper = true
        defer { isReadingViewHelper = wasReading }
        let value = try expression(syntax)
        return solver.shallow(value.type) == .view ? value : nil
    }

    func isViewHelperReference(_ syntax: ExprSyntax) -> Bool {
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            return isViewHelperName(reference.baseName.text, method: false) && lookup(reference.baseName.text).map(isSelfMember) != false
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" {
            return isViewHelperName(member.declName.baseName.text, method: false)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else { return false }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            return isViewHelperName(reference.baseName.text, method: true) && lookup(reference.baseName.text).map(isSelfMember) != false
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self), member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" {
            return isViewHelperName(member.declName.baseName.text, method: true)
        }
        return false
    }

    func helperFunction(of call: Expr) -> FunctionDecl? {
        if case .call(let function, _) = call.kind { return function }
        return nil
    }

    private func isViewHelperName(_ name: String, method: Bool) -> Bool {
        guard name != "body", case .variable(let selfVariable)? = lookup("self"),
              case .structure(let structure) = solver.shallow(selfVariable.type),
              let table = members[ObjectIdentifier(structure)] else {
            return false
        }
        if method { return table.methods[name]?.contains { $0.result == .view } == true || table.genericMethods[name]?.returnsView == true }
        return table.computed[name]?.result == .view
    }

    private func isSelfMember(_ resolution: NameLookup) -> Bool {
        if case .selfMember = resolution { return true }
        return false
    }

    func viewBuilderChildren(_ syntax: CodeBlockItemListSyntax) throws -> [Expr] {
        if hasBuilderDeclarations(syntax) {
            return [try declarationBuilder(syntax)]
        }
        return try syntax.map(viewBuilderItem)
    }

    private func viewBuilderItem(_ item: CodeBlockItemSyntax) throws -> Expr {
        if case .stmt(let statement) = item.item, let value = statement.as(ExpressionStmtSyntax.self)?.expression {
            if let conditional = value.as(IfExprSyntax.self) {
                return try viewConditional(conditional)
            }
            if let choice = value.as(SwitchExprSyntax.self) {
                return try viewSwitch(choice)
            }
        }
        guard case .expr(let value) = item.item else {
            throw failure(.unsupportedSyntax, at: position(of: item), item: "statement in a view builder", alternative: "use only view expressions")
        }
        if let conditional = value.as(IfExprSyntax.self) {
            return try viewConditional(conditional)
        }
        if let choice = value.as(SwitchExprSyntax.self) {
            return try viewSwitch(choice)
        }
        return isBuildingChart ? try chartContentExpression(value) : try viewExpression(value).expression
    }

    private func hasBuilderDeclarations(_ syntax: CodeBlockItemListSyntax) -> Bool {
        syntax.contains { item in
            if case .decl(let declaration) = item.item { return declaration.is(VariableDeclSyntax.self) }
            return false
        }
    }

    private func builderDeclaration(_ item: CodeBlockItemSyntax, into statements: inout [Stmt]) throws -> Bool {
        guard case .decl(let declaration) = item.item, let node = declaration.as(VariableDeclSyntax.self) else { return false }
        var outerChecks = deferredChecks
        deferredChecks = []
        defer {
            outerChecks.append(contentsOf: deferredChecks)
            deferredChecks = outerChecks
        }
        do {
            try variableDeclaration(node, into: &statements)
            if node.bindingSpecifier.tokenKind == .keyword(.var), !isBindableAttribute(node.attributes) {
                markViewBuilderVariables(node.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text })
            }
        } catch {
            deferredChecks.removeAll()
            throw error
        }
        return true
    }

    private func declarationBuilder(_ syntax: CodeBlockItemListSyntax) throws -> Expr {
        let at = syntax.first.map { position(of: $0) } ?? 0
        return try withScope {
            let result = Variable(name: "", isMutable: true, type: .array(.view), owner: currentFunction)
            let resultExpr = Expr(.variable(result), type: .array(.view), position: at)
            var statements: [Stmt] = [.assign(target: resultExpr, value: Expr(.arrayLiteral([]), type: .array(.view), position: at), position: at)]
            for item in syntax {
                if try builderDeclaration(item, into: &statements) { continue }
                let view = try viewBuilderItem(item)
                statements.append(.expression(Expr(.builtin(.arrayAppend, [resultExpr, view]), type: .void, position: at)))
            }
            return Expr(.viewStatements(statements, result: result), type: .array(.view), position: at)
        }
    }

    private func rootWithDeclarations(_ syntax: CodeBlockItemListSyntax, name: String, at: Int32) throws -> Expr {
        try withScope {
            let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
            var statements: [Stmt] = []
            var roots = 0
            for item in syntax {
                if try builderDeclaration(item, into: &statements) { continue }
                roots += 1
                guard roots == 1 else {
                    throw failure(.unsupportedSyntax, at: position(of: item), item: "\(name) must contain exactly one view", alternative: "wrap the views in a VStack")
                }
                let view = try viewBuilderItem(item)
                statements.append(.assign(target: Expr(.variable(result), type: .view, position: at), value: view, position: at))
            }
            guard roots == 1 else {
                throw failure(.unsupportedSyntax, at: at, item: "\(name) must contain exactly one view", alternative: "wrap the views in a VStack")
            }
            return Expr(.viewStatements(statements, result: result), type: .view, position: at)
        }
    }

    func groupedChildren(_ children: [Expr], at: Int32) -> Expr {
        conditionalBranch(0, children, at: at)
    }

    func childrenList(_ children: [Expr], at: Int32) -> Expr {
        if children.count == 1, case .array = solver.shallow(children[0].type) { return children[0] }
        return Expr(.arrayLiteral(children), type: .array(.view), position: at)
    }

    func enterNestedView(at: Int32) throws {
        viewDepth += 1
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
    }

    private func viewSwitch(_ syntax: SwitchExprSyntax) throws -> Expr {
        viewBranchDepth += 1
        defer { viewBranchDepth -= 1 }
        let at = position(of: syntax)
        let count = syntax.cases.count
        guard count > 0 else {
            throw failure(.unsupportedSyntax, at: at, item: "switch with no cases in a view builder")
        }
        let depth = max(1, branchBits(0, of: count).count)
        defer { viewDepth -= depth }
        viewDepth += depth - 1
        try enterNestedView(at: at)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let statement = try switchOver(syntax) { body, index in
            let children = try viewBuilderChildren(body)
            return [assignView(branchPath(index, of: count, children, at: at), to: result, at: at)]
        }
        return Expr(.viewStatements([statement], result: result), type: .view, position: at)
    }

    private func branchPath(_ index: Int, of count: Int, _ children: [Expr], at: Int32) -> Expr {
        let path = branchBits(index, of: count)
        var node = conditionalBranch(path.last ?? 0, children, at: at)
        for bit in path.dropLast().reversed() {
            node = conditionalBranch(bit, [node], at: at)
        }
        return node
    }

    private func branchBits(_ index: Int, of count: Int) -> [Int] {
        var bits: [Int] = []
        var index = index
        var count = count
        while count > 1 {
            let first = (count + 1) / 2
            if index < first {
                bits.append(0)
                count = first
            } else {
                bits.append(1)
                index -= first
                count -= first
            }
        }
        return bits
    }

    private func assignView(_ view: Expr, to result: Variable, at: Int32) -> Stmt {
        .assign(target: Expr(.variable(result), type: .view, position: at), value: view, position: at)
    }

    private func viewConditional(_ syntax: IfExprSyntax) throws -> Expr {
        viewBranchDepth += 1
        defer { viewBranchDepth -= 1 }
        let at = position(of: syntax)
        defer { viewDepth -= 1 }
        try enterNestedView(at: at)
        guard syntax.conditions.count <= maximumConditions else {
            throw failure(.unsupportedSyntax, at: at, item: "too many conditions in an if")
        }
        if syntax.conditions.contains(where: { if case .expression = $0.condition { false } else { true } }) {
            return try viewConditionalWithBindings(syntax, at: at)
        }
        let plainConditions = syntax.conditions.compactMap { element -> ExprSyntax? in
            if case .expression(let value) = element.condition { value } else { nil }
        }
        var condition: Expr?
        for value in plainConditions {
            let test = try coerce(try expression(value, expected: .bool), to: .bool, syntax: value)
            condition = condition.map { Expr(.logicalAnd($0, test), type: .bool, position: at) } ?? test
        }
        guard let condition else {
            throw failure(.unsupportedSyntax, at: at, item: "if without a condition")
        }
        let otherwise: [Expr]
        switch syntax.elseBody {
        case .codeBlock(let block): otherwise = try viewBuilderChildren(block.statements)
        case .ifExpr(let next): otherwise = [try viewConditional(next)]
        case nil: otherwise = []
        }
        let first = conditionalBranch(0, try viewBuilderChildren(syntax.body.statements), at: at)
        let second = conditionalBranch(1, otherwise, at: at)
        return Expr(.ternary(condition, first, second), type: .view, position: at)
    }

    private func viewConditionalWithBindings(_ syntax: IfExprSyntax, at: Int32) throws -> Expr {
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let statement: Stmt = try withScope {
            let resolved = try conditions(syntax.conditions)
            markViewBuilderVariables(Array(scope.variables.keys))
            let first = conditionalBranch(0, try viewBuilderChildren(syntax.body.statements), at: at)
            let otherwise: [Expr] = try outerScoped {
                switch syntax.elseBody {
                case .codeBlock(let block): try viewBuilderChildren(block.statements)
                case .ifExpr(let next): [try viewConditional(next)]
                case nil: []
                }
            }
            let second = conditionalBranch(1, otherwise, at: at)
            return .ifElse(resolved, then: [assignView(first, to: result, at: at)], otherwise: [assignView(second, to: result, at: at)])
        }
        return Expr(.viewStatements([statement], result: result), type: .view, position: at)
    }

    private func conditionalBranch(_ index: Int, _ children: [Expr], at: Int32) -> Expr {
        let branch = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        let list = childrenList(children, at: at)
        return Expr(.view(api: conditionalAPI, arguments: [branch, list]), type: .view, position: at)
    }

    func childView(_ structure: StructDecl, _ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard let body = members[ObjectIdentifier(structure)]?.computed["body"], body.result == .view else {
            throw failure(.unsupportedSyntax, at: at, item: "\(structure.name) used as a view")
        }
        let wasBuildingView = isBuildingView
        isBuildingView = true
        defer { isBuildingView = wasBuildingView }
        let instance = try structInitializerCall(structure, call, at: at)
        try rejectThrowingViewInitializer(instance, of: structure, at: at)
        nextViewSite += 1
        let view = Expr(.call(body, [instance]), type: .view, position: at)
        return Expr(.viewScope(site: nextViewSite, view), type: .view, position: at)
    }

    func rejectThrowingViewInitializer(_ instance: Expr, of structure: StructDecl, at: Int32) throws {
        guard case .call(let initializer, _) = instance.kind, initializer.isThrowing else { return }
        throw failure(
            .unhandledError, at: at, item: "\(structure.name) is created as a view by an initializer that throws, which a view builder cannot handle",
            alternative: "make the initializer non-throwing and validate its input in the view's body"
        )
    }

    private func missingIDAlternative(_ type: TypeRef, name: String) -> String {
        switch solver.shallow(type) {
        case .structure: "add id: \\.field, or make the type Identifiable"
        case .enumeration(let enumeration) where !enumeration.hasPayloads: "add id: \\.self"
        case .enumeration, .swiftUIValue: "loop over the indices: \(name)(values.indices, id: \\.self)"
        default: "add id: \\.self"
        }
    }

    var shorthandElement: String { "$0" }

    func forEachView(_ call: FunctionCallExprSyntax, name: String = "ForEach", ignoring ignored: String? = nil, at: Int32) throws -> Expr {
        viewBranchDepth += 1
        defer { viewBranchDepth -= 1 }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "multiple trailing closures")
        }
        var arguments = Array(call.arguments.filter { ignored == nil || $0.label?.text != ignored })
        var content = call.trailingClosure
        if content == nil, let last = arguments.last, last.label?.text == "content",
           let closure = last.expression.as(ClosureExprSyntax.self) {
            content = closure
            arguments.removeLast()
        }
        guard let content else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) without a content closure")
        }
        guard let data = arguments.first, data.label == nil, arguments.count <= 2 else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) arguments", alternative: "write \(name)(items, id: \\.self) { item in ... }")
        }
        let idArgument = arguments.dropFirst().first
        if let idArgument, idArgument.label?.text != "id" {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) argument \(idArgument.label?.text ?? "_")")
        }
        let parameters = try forEachParameters(content, name: name, at: at)
        if let bindings = try bindingCollection(data.expression) {
            return try forEachOverBindings(bindings, data: data.expression, parameters: parameters, id: idArgument?.expression, content: content, name: name, at: at)
        }
        if let projected = parameters.compactMap({ $0 }).first(where: { $0.hasPrefix("$") && $0 != shorthandElement }) {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) parameter \(projected) over values that are not a binding", alternative: "loop over a binding, as in \(name)($items) { $item in ... }")
        }
        let parameter = parameters.count == 1 ? parameters[0] : "$pair"
        let firstVariable = solver.variableCount
        let (source, elementType, isConstantRange) = try forEachSource(data.expression, name: name, at: at)
        if solver.isLiteralVariable(elementType) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        return try withScope {
            if content.signature == nil { scope.shorthandClosure = content.id }
            let element = Variable(name: parameter ?? "_", isMutable: false, type: elementType, owner: currentFunction)
            if parameters.count == 2 {
                guard isPair(elementType) else {
                    throw failure(.typeMismatch, at: at, item: "\(name) content takes 2 parameters, expected 1", alternative: "loop over items.enumerated() to get an index and an item")
                }
                try bindPairAliases(parameters, to: element, in: scope, at: at)
            } else if parameter != nil {
                scope.variables[element.name] = element
            }
            let id: Expr
            var taggedID: Expr?
            var idKind = unscrollableRowIdentity
            let elementValue = { Expr(.variable(element), type: element.type, position: at) }
            if let idArgument {
                id = try forEachID(idArgument.expression, element: elementValue(), name: name, at: at)
                idKind = lastRowIdentityKind
                taggedID = usesSelection ? try forEachIDValue(idArgument.expression, element: elementValue(), name: name, at: at) : nil
            } else if isConstantRange {
                id = Expr(.variable(element), type: .int, position: at)
                taggedID = offsetInRange(elementValue(), source: source, at: at)
            } else if let identifiable = try identifiableID(of: elementValue(), at: at) {
                id = identifiable
                idKind = lastRowIdentityKind
                taggedID = usesSelection ? try identifiableValue(of: elementValue(), at: at) : nil
            } else {
                throw failure(.unsupportedSyntax, at: at, item: "\(name) without id:", alternative: missingIDAlternative(elementType, name: name))
            }
            let body = try escapingRowContent(at: position(of: content)) { try viewBuilderChildren(content.statements) }
            let lazySite = lazyRowSite(of: call, name: name, ignoring: ignored)
            let taggedRows = taggedID.map { implicitlyTagged(body, id: $0, at: at) } ?? body
            let views = Expr(.forEachViews(element: element, source: source, id: id, idKind: idKind, body: lazySite == nil ? taggedRows : body), type: .view, position: at)
            if let lazySite {
                noteLazyRowCandidate(views, container: lazySite, eagerRows: taggedRows)
            }
            forEachRowSites.append(LazyRowCandidate(expression: views, owner: currentFunction))
            return views
        }
    }

    func listOverData(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard let api = importedAPIs("List.init").first(where: { api in
            api.isCallable && api.parameters.count == 1 && api.parameters[0].kind == .viewBuilder && api.parameters[0].label == "content"
        }) else {
            throw failure(.unsupportedType, at: at, item: "view List")
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        let rows = try forEachView(call, name: "List", at: at)
        return Expr(.view(api: api.id, arguments: [childrenList([rows], at: at)]), type: .view, position: at)
    }

    func chartOverData(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard let api = importedAPIs("Chart.init").first(where: { api in
            api.isCallable && api.parameters.count == 1 && api.parameters[0].kind == .chartBuilder
        }) else {
            throw failure(.unsupportedType, at: at, item: "view Chart")
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        let wasBuildingChart = isBuildingChart
        isBuildingChart = true
        defer { isBuildingChart = wasBuildingChart }
        let rows = try forEachView(call, name: "Chart", at: at)
        try requireAvailable(api, at: at)
        return Expr(.view(api: api.id, arguments: [childrenList([rows], at: at)]), type: .view, position: at)
    }

    private func forEachParameters(_ content: ClosureExprSyntax, name owner: String, at: Int32) throws -> [String?] {
        guard let signature = content.signature else {
            switch shorthandParameterCount(content) {
            case 1:
                return [shorthandElement]
            case 0:
                throw failure(.unsupportedSyntax, at: at, item: "\(owner) content without a parameter", alternative: "write { item in ... } or use $0")
            default:
                throw failure(.typeMismatch, at: at, item: "\(owner) content that uses $1, which takes one parameter", alternative: "use $0, or name the parameter as in { item in ... }")
            }
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1 || names.count == 2 else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) content signature \(text(of: signature))", alternative: "write { item in ... }")
        }
        return try names.map { name in
            switch name.name.tokenKind {
            case .identifier(let text), .dollarIdentifier(let text): return text
            case .wildcard: return nil
            default: throw failure(.unsupportedSyntax, at: at, item: "\(owner) parameter \(text(of: name))", alternative: "write { item in ... }")
            }
        }
    }

    private func forEachSource(_ syntax: ExprSyntax, name owner: String, at: Int32) throws -> (ForEachSource, TypeRef, Bool) {
        if let range = try rangeBounds(syntax) {
            let lower = try coerceResolved(range.lower, to: .int, at: at)
            let upper = try coerceResolved(range.upper, to: .int, at: at)
            let isConstant = isIntegerLiteral(lower) && isIntegerLiteral(upper) && !range.inclusive
            return (.range(lower: lower, upper: upper, inclusive: range.inclusive), .int, isConstant)
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "indices",
           member.declName.argumentNames == nil, let baseSyntax = member.base {
            let base = try expression(baseSyntax)
            guard case .array = solver.shallow(base.type) else {
                throw failure(.unsupportedType, at: at, item: "\(owner) over \(text(of: syntax))")
            }
            let zero = Expr(.integerLiteral(0, 0), type: .int, position: at)
            let count = Expr(.builtin(.arrayCount, [base]), type: .int, position: at)
            return (.range(lower: zero, upper: count, inclusive: false), .int, false)
        }
        let iterated = try expression(syntax)
        var collection = enumeratedPairs(iterated)?.pairs ?? iterated
        if case .sequence(let kind, _) = solver.shallow(collection.type), [.set, .dictionary, .dictionaryKeys, .dictionaryValues].contains(kind) {
            throw failure(
                .unsupportedType,
                at: at,
                item: "\(owner) over \(solver.describe(collection.type)), which is not a random-access collection",
                alternative: "sort it into an array first, as in \(owner)(values.sorted(), id: \\.self)"
            )
        }
        if case .sequence(_, let element) = solver.shallow(collection.type) {
            collection = asArray(collection, element: element)
        }
        guard case .array(let element) = solver.shallow(collection.type) else {
            if solver.isPoisoned(collection.type) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) over \(solver.describe(collection.type))", alternative: "pass an array or a range")
        }
        return (.array(collection), element, false)
    }

    private func offsetInRange(_ element: Expr, source: ForEachSource, at: Int32) -> Expr {
        guard case .range(let lower, _, _) = source, case .integerLiteral(let value?, _) = lower.kind else { return element }
        let start = Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
        return Expr(.arithmetic(.subtract, element, start), type: .int, position: at)
    }

    private func isIntegerLiteral(_ value: Expr) -> Bool {
        if case .integerLiteral = value.kind { return true }
        return false
    }

    private func forEachOverBindings(
        _ bindings: Expr,
        data: ExprSyntax,
        parameters: [String?],
        id idSyntax: ExprSyntax?,
        content: ClosureExprSyntax,
        name: String,
        at: Int32
    ) throws -> Expr {
        guard case .stateBox(let collection) = solver.shallow(bindings.type), case .array(let elementType) = solver.shallow(collection) else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) over \(solver.describe(bindings.type))", alternative: "pass a binding to an array, as in \(name)($items)")
        }
        guard parameters.count == 1 else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) over a binding with \(parameters.count) parameters", alternative: "write { $item in ... }")
        }
        if case .projection(_, let steps) = bindings.kind, steps.contains(where: { $0.index.map(isStableIndex) == false }) {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) over a binding reached through a subscript with a computed index", alternative: "pass the array's own binding, as in \(name)($items)")
        }
        let zero = Expr(.integerLiteral(0, 0), type: .int, position: at)
        let count = Expr(.builtin(.arrayCount, [Expr(.bindingValue(bindings), type: collection, position: at)]), type: .int, position: at)
        let dataScope = scope
        return try withScope {
            if content.signature == nil { scope.shorthandClosure = content.id }
            let index = Variable(name: "$index", isMutable: false, type: .int, owner: currentFunction)
            let element: () throws -> Expr = { [unowned self] in
                let collectionBinding = try self.inScope(dataScope) { try self.expression(data) }
                self.recordUse(of: index)
                return self.elementBinding(collectionBinding, index: Expr(.variable(index), type: .int, position: at), element: elementType, at: at)
            }
            let value: () throws -> Expr = { Expr(.bindingValue(try element()), type: elementType, position: at) }
            if let parameter = parameters[0] {
                scope.valueAliases[parameter] = element
                if parameter.hasPrefix("$"), parameter != shorthandElement {
                    scope.valueAliases[String(parameter.dropFirst())] = value
                }
            }
            let id: Expr
            var taggedID: Expr?
            if let idSyntax {
                id = try forEachID(idSyntax, element: try value(), name: name, at: at)
                taggedID = usesSelection ? try forEachIDValue(idSyntax, element: try value(), name: name, at: at) : nil
            } else if let identifiable = try identifiableID(of: try value(), at: at) {
                id = identifiable
                taggedID = usesSelection ? try identifiableValue(of: try value(), at: at) : nil
            } else {
                throw failure(.unsupportedSyntax, at: at, item: "\(name) without id:", alternative: missingIDAlternative(elementType, name: name))
            }
            let idKind = lastRowIdentityKind
            let body = try escapingRowContent(at: position(of: content)) { try viewBuilderChildren(content.statements) }
            let rows = taggedID.map { implicitlyTagged(body, id: $0, at: at) } ?? body
            let source = ForEachSource.range(lower: zero, upper: count, inclusive: false)
            return Expr(.forEachViews(element: index, source: source, id: id, idKind: idKind, body: rows), type: .view, position: at)
        }
    }

    private func isStableIndex(_ index: Expr) -> Bool {
        switch index.kind {
        case .variable(let variable): !variable.isMutable
        case .integerLiteral: true
        default: false
        }
    }

    private func bindingCollection(_ syntax: ExprSyntax) throws -> Expr? {
        var root = syntax
        while let next = spineChild(of: root) {
            root = next
        }
        guard let reference = root.as(DeclReferenceExprSyntax.self), reference.baseName.text.hasPrefix("$") else { return nil }
        return try expression(syntax)
    }

    private func forEachID(_ syntax: ExprSyntax, element base: Expr, name owner: String, at: Int32) throws -> Expr {
        try rowKey(try forEachIDValue(syntax, element: base, name: owner, at: at), owner: owner, at: at)
    }

    private func forEachIDValue(_ syntax: ExprSyntax, element base: Expr, name owner: String, at: Int32) throws -> Expr {
        guard let path = syntax.as(KeyPathExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) id \(text(of: syntax))", alternative: "use id: \\.self or id: \\.field")
        }
        if let root = path.root {
            let rootType = try resolveType(root)
            guard solver.unify(rootType, base.type) else {
                throw failure(.typeMismatch, at: at, item: "\(owner) id \(text(of: syntax)) starts from \(solver.describe(rootType)), expected \(solver.describe(base.type))")
            }
        }
        let names = try keyPathNames(path, owner: "\(owner) id")
        let reported = diagnostics.count
        let value: Expr
        do {
            value = try keyPathValue(names, from: base, at: at)
        } catch {
            if diagnostics.count == reported + 1, let detail = diagnostics.popLast() {
                report(detail.code, at: at, item: "\(owner) id \(text(of: syntax)), because of \(detail.item)", alternative: detail.alternative)
            }
            throw error
        }
        return value
    }
}

private let conditionalAPI = -3

private let maximumConditions = 64

extension Resolver {
    func escapingRowContent<Result>(at: Int32, _ body: () throws -> Result) rethrows -> Result {
        escapingRowPositions.append(at)
        defer { escapingRowPositions.removeLast() }
        return try body()
    }
}
