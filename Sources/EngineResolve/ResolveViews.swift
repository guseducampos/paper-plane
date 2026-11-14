import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let rootViewName = "ContentView"

extension Resolver {
    func findSwiftUIImport(in tree: SourceFileSyntax) {
        let imported = tree.statements.compactMap { item -> String? in
            guard case .decl(let declaration) = item.item, let node = declaration.as(ImportDeclSyntax.self) else {
                return nil
            }
            return text(of: node.path)
        }
        importsSwiftUI = imported.contains("SwiftUI")
        importsCharts = imported.contains(chartsModule)
    }

    func importedAPIs(_ key: String) -> [ViewAPI] {
        (swiftUIAPIsByName[key] ?? []).filter { $0.module != chartsModule || importsCharts }
    }

    func checkIdentifiableConformances() {
        for structure in structs.values {
            guard let at = identifiableStructs[ObjectIdentifier(structure)] else { continue }
            guard let field = structure.fields.first(where: { $0.name == "id" && !$0.isStateBox }) else {
                if members[ObjectIdentifier(structure)]?.computed["id"] != nil {
                    report(.unsupportedSyntax, at: at, item: "computed id of an Identifiable type", alternative: "store the id: let id: Int")
                } else {
                    report(.typeMismatch, at: at, item: "type '\(structure.name)' does not conform to protocol 'Identifiable'", alternative: "add let id: Int")
                }
                continue
            }
            let required = identifiableAccess[ObjectIdentifier(structure)] ?? .internal
            if field.accessRank < required {
                report(.typeMismatch, at: at, item: "property 'id' must be declared \(required) to satisfy 'Identifiable'")
            }
            let type = solver.shallow(field.type)
            if type != .int, type != .string, !solver.isPoisoned(field.type) {
                report(.unsupportedType, at: at, item: "Identifiable id of type \(solver.describe(field.type))", alternative: "use an Int or String id")
            }
        }
    }

    func identifiableID(of element: Variable, at: Int32) throws -> Expr? {
        if case .enumeration(let enumeration) = solver.shallow(element.type), identifiableEnums[ObjectIdentifier(enumeration)] != nil {
            guard let getter = members[ObjectIdentifier(enumeration)]?.computed["id"], [.int, .string].contains(solver.shallow(getter.result)) else {
                throw ResolveAbort()
            }
            let base = Expr(.variable(element), type: element.type, position: at)
            return Expr(.call(getter, [base]), type: getter.result, position: at)
        }
        guard case .structure(let structure) = solver.shallow(element.type), identifiableStructs[ObjectIdentifier(structure)] != nil else {
            return nil
        }
        guard let index = structure.fields.firstIndex(where: { $0.name == "id" && !$0.isStateBox }),
              [.int, .string].contains(solver.shallow(structure.fields[index].type)) else {
            throw ResolveAbort()
        }
        let base = Expr(.variable(element), type: element.type, position: at)
        return Expr(.field(base, index), type: structure.fields[index].type, position: at)
    }

    func isStateDeclaration(_ node: VariableDeclSyntax) -> Bool {
        guard importsSwiftUI, node.attributes.count == 1 else { return false }
        let wrapper = String(text(of: node.attributes).dropFirst())
        return (wrapper == "State" || wrapper == "Binding") && structs[wrapper] == nil && enums[wrapper] == nil
    }

    func stateSlot(_ field: StructField, in structure: StructDecl, defaultValue: Expr) -> Expr {
        let boxes = structure.fields.filter(\.isStateBox)
        let index = boxes.firstIndex { $0 === field } ?? boxes.count
        return Expr(.stateSlot(index: index, defaultValue: defaultValue), type: field.type, position: defaultValue.position)
    }

    func resolveStateProperty(_ node: VariableDeclSyntax, in structure: StructDecl) {
        let at = position(of: node)
        let isBinding = text(of: node.attributes) == "@Binding"
        let wrapper = text(of: node.attributes)
        guard viewStructs[ObjectIdentifier(structure)] != nil else {
            report(.unsupportedSyntax, at: at, item: "\(wrapper) outside a view")
            return
        }
        guard node.bindingSpecifier.tokenKind == .keyword(.var), node.bindings.count == 1, let binding = node.bindings.first,
              binding.accessorBlock == nil, let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
            report(.unsupportedSyntax, at: at, item: "\(wrapper) needs a single var")
            return
        }
        let isOptional = binding.typeAnnotation?.type.is(OptionalTypeSyntax.self) == true
        if isBinding ? binding.initializer != nil || binding.typeAnnotation == nil : binding.initializer == nil && !isOptional {
            report(.unsupportedSyntax, at: at, item: isBinding ? "@Binding needs a type and no default" : "@State needs a default value")
            return
        }
        var type: TypeRef = solver.fresh()
        if let annotation = binding.typeAnnotation?.type {
            type = (try? resolveType(annotation)) ?? solver.freshPoison()
        }
        let name = identifier.identifier.text
        let isRepeated = structure.fields.contains { field in
            field.name == name || field.name == "_\(name)" || (field.isStateBox && "_\(field.name)" == name)
        }
        if isRepeated {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let field = StructField(name: name, isMutable: false, type: .stateBox(type), hasDefault: !isBinding)
        field.isStateBox = true
        field.isPrivate = node.modifiers.contains { $0.name.text == "private" }
        structure.fields.append(field)
        if isBinding { return }
        if let initializer = binding.initializer?.value {
            pendingFieldDefaults.append(PendingFieldDefault(owner: structure, field: field, value: initializer, isAnnotated: binding.typeAnnotation != nil))
        } else {
            field.defaultValue = stateSlot(field, in: structure, defaultValue: Expr(.nilLiteral, type: type, position: at))
        }
    }

    func projectedState(_ name: String, at: Int32) throws -> Expr {
        guard let selfVariable = enclosingSelf(withMember: name), case .structure(let structure) = solver.shallow(selfVariable.type),
              let index = structure.fields.firstIndex(where: { $0.name == name && $0.isStateBox }) else {
            throw failure(.unknownName, at: at, item: "$\(name)")
        }
        recordUse(of: selfVariable)
        let base = Expr(.variable(selfVariable), type: selfVariable.type, position: at)
        return Expr(.field(base, index), type: structure.fields[index].type, position: at)
    }

    func makeActionInvoker() -> FunctionDecl {
        let function = FunctionDecl(name: "invokeAction", position: 0)
        let type = TypeRef.function(parameters: [], result: .void)
        let closure = Variable(name: "action", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: closure, defaultValue: nil)]
        let callee = Expr(.variable(closure), type: type, position: 0)
        function.body = [.expression(Expr(.closureCall(callee, []), type: .void, position: 0))]
        allFunctions.append(function)
        return function
    }

    func rejectGlobalShadowedByViewMember(_ name: String, at: Int32) throws {
        if let fieldDefaultOwner, isMember(name, of: fieldDefaultOwner) {
            throw failure(.ambiguous, at: at, item: "\(name) is a member of \(fieldDefaultOwner.name), so a default cannot call it")
        }
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if case .structure(let structure)? = current.selfVariable?.type, isViewMember(name, of: structure) {
                throw failure(.ambiguous, at: at, item: "\(name) means the View member here, not the global", alternative: "rename the global")
            }
            function = current.parent
        }
    }

    private func isMember(_ name: String, of structure: StructDecl) -> Bool {
        hasMember(name, on: .structure(structure)) || structure.fields.contains { $0.name == name }
            || isViewMember(name, of: structure)
    }

    private func isViewMember(_ name: String, of structure: StructDecl) -> Bool {
        guard viewStructs[ObjectIdentifier(structure)] != nil else { return false }
        let isStateStorage = name.hasPrefix("_")
            && structure.fields.contains { $0.isStateBox && $0.name == String(name.dropFirst()) }
        let isChartsMember = importsCharts && chartsViewMemberNames.contains(name)
        return swiftUIViewMemberNames.contains(name) || isChartsMember || isStateStorage || name == "Body"
    }

    func rejectRecursiveViewHelpers() {
        let helpers = Set(viewHelpers.map(ObjectIdentifier.init))
        var calls: [ObjectIdentifier: [FunctionDecl]] = [:]
        for helper in viewHelpers {
            var found: [FunctionDecl] = []
            for statement in helper.body {
                for expression in statement.expressions {
                    collectHelperCalls(expression, helpers: helpers, into: &found)
                }
            }
            calls[ObjectIdentifier(helper)] = found
        }
        for component in stronglyConnectedHelpers(calls) {
            let isCycle = component.count > 1 || component.contains { helper in
                calls[ObjectIdentifier(helper)]?.contains { $0 === helper } == true
            }
            guard isCycle else { continue }
            for helper in component {
                report(.unsupportedSyntax, at: helper.position, item: "view helper \(helper.name) that reaches itself", alternative: "use a child view struct for recursion")
            }
        }
        rejectButtonsInsideButtonLabels(calls)
    }

    private func rejectButtonsInsideButtonLabels(_ calls: [ObjectIdentifier: [FunctionDecl]]) {
        let buttons = Set(swiftUIAPIsByName["Button.init"]?.map(\.id) ?? [])
        for (helper, at) in helpersInsideButtons {
            var seen = Set<ObjectIdentifier>()
            var pending = [helper]
            while let next = pending.popLast() {
                guard seen.insert(ObjectIdentifier(next)).inserted else { continue }
                if next.body.contains(where: { $0.expressions.contains { buildsView(in: $0, apis: buttons) } }) {
                    report(.unsupportedSyntax, at: at, item: "Button inside a Button, through view helper \(helper.name)", alternative: "put the buttons side by side")
                    break
                }
                pending.append(contentsOf: calls[ObjectIdentifier(next)] ?? [])
            }
        }
    }

    private func buildsView(in expression: Expr, apis: Set<Int>) -> Bool {
        if case .view(let api, _) = expression.kind, apis.contains(api) { return true }
        return expression.children.contains { buildsView(in: $0, apis: apis) }
    }

    private func stronglyConnectedHelpers(_ calls: [ObjectIdentifier: [FunctionDecl]]) -> [[FunctionDecl]] {
        var index: [ObjectIdentifier: Int] = [:]
        var low: [ObjectIdentifier: Int] = [:]
        var onStack = Set<ObjectIdentifier>()
        var stack: [FunctionDecl] = []
        var components: [[FunctionDecl]] = []
        var counter = 0
        for root in viewHelpers where index[ObjectIdentifier(root)] == nil {
            var work: [(FunctionDecl, Int)] = [(root, 0)]
            while let (current, next) = work.last {
                let key = ObjectIdentifier(current)
                if next == 0 {
                    index[key] = counter
                    low[key] = counter
                    counter += 1
                    stack.append(current)
                    onStack.insert(key)
                }
                let callees = calls[key] ?? []
                if next < callees.count {
                    work[work.count - 1].1 += 1
                    let callee = callees[next]
                    let calleeKey = ObjectIdentifier(callee)
                    if index[calleeKey] == nil {
                        work.append((callee, 0))
                    } else if onStack.contains(calleeKey) {
                        low[key] = min(low[key] ?? 0, index[calleeKey] ?? 0)
                    }
                    continue
                }
                work.removeLast()
                if let parent = work.last {
                    let parentKey = ObjectIdentifier(parent.0)
                    low[parentKey] = min(low[parentKey] ?? 0, low[key] ?? 0)
                }
                if low[key] == index[key] {
                    var component: [FunctionDecl] = []
                    while let member = stack.popLast() {
                        onStack.remove(ObjectIdentifier(member))
                        component.append(member)
                        if member === current { break }
                    }
                    components.append(component)
                }
            }
        }
        return components
    }

    private func collectHelperCalls(_ expression: Expr, helpers: Set<ObjectIdentifier>, into found: inout [FunctionDecl]) {
        if case .call(let function, _) = expression.kind, helpers.contains(ObjectIdentifier(function)) {
            found.append(function)
        }
        for child in expression.children {
            collectHelperCalls(child, helpers: helpers, into: &found)
        }
    }

    func checkViewConformances() {
        for (identifier, at) in viewStructs {
            guard let table = members[identifier] else { continue }
            guard let body = table.computed["body"] else {
                report(.typeMismatch, at: at, item: "a View needs var body: some View")
                continue
            }
            if body.result == .swiftUIValue(textValueType) {
                report(.unsupportedSyntax, at: body.position, item: "var body: Text", alternative: "write var body: some View")
                continue
            }
            if (body.result != .view && !solver.isPoisoned(body.result)) || body.isBelowInternalAccess {
                report(.typeMismatch, at: at, item: "a View needs var body: some View")
            }
        }
    }

    func makeRootView() -> FunctionDecl? {
        guard let structure = structs[rootViewName], let at = viewStructs[ObjectIdentifier(structure)],
              let table = members[ObjectIdentifier(structure)] else {
            return nil
        }
        let isCreatable = table.initializers.contains { initializer in
            !initializer.isPrivate && initializer.parameters.allSatisfy { $0.defaultValue != nil }
        }
        guard isCreatable else {
            report(.wrongArguments, at: at, item: "\(rootViewName) needs an initializer with no arguments")
            return nil
        }
        guard let body = table.computed["body"], body.result == .view else { return nil }
        let function = FunctionDecl(name: "rootView", position: at)
        function.result = .view
        allFunctions.append(function)
        let setup = FunctionDecl(name: "rootSetup", position: at)
        allFunctions.append(setup)
        rootSetup = setup
        let instance = Variable(name: "rootInstance", isMutable: true, type: .structure(structure), owner: main)
        instance.isFileScope = true
        instance.isGlobal = true
        let reference = Expr(.variable(instance), type: instance.type, position: at)
        function.body = [.returnValue(Expr(.call(body, [reference]), type: .view, position: at), position: at)]
        let functionScope = Scope(parent: mainScope)
        deferredBodies.append(DeferredBody { [unowned self] in
            withFunctionContext(setup, scope: functionScope) {
                let start = solver.variableCount
                defer { finishStatement(typeVariablesFrom: start) }
                isBuildingView = true
                defer { isBuildingView = false }
                if let root = try? structInitializer(structure, CallArguments(items: []), at: at) {
                    setup.body = [.declare(instance, root)]
                }
            }
        })
        return function
    }

    func resolveViewBody(of function: FunctionDecl, statementsOf syntax: CodeBlockItemListSyntax, scope functionScope: Scope, isBuilder: Bool) {
        withFunctionContext(function, scope: functionScope) {
            let start = solver.variableCount
            defer { finishStatement(typeVariablesFrom: start) }
            do {
                if isBuilder, hasBuilderDeclarations(syntax) {
                    function.body = [.returnValue(try rootWithDeclarations(syntax, name: function.name, at: function.position), position: function.position)]
                    return
                }
                let views = isBuilder ? try viewBuilderChildren(syntax) : [try singleViewExpression(syntax, at: function.position)]
                guard views.count == 1, let root = views.first else {
                    let at = syntax.dropFirst().first.map { position(of: $0) } ?? function.position
                    throw failure(.unsupportedSyntax, at: at, item: "\(function.name) must contain exactly one view", alternative: "wrap the views in a VStack")
                }
                function.body = [.returnValue(root, position: function.position)]
            } catch {
                function.body = []
            }
        }
    }

    private func singleViewExpression(_ syntax: CodeBlockItemListSyntax, at: Int32) throws -> Expr {
        guard let item = syntax.first else {
            throw failure(.unsupportedSyntax, at: at, item: "empty view helper", alternative: "return one view")
        }
        guard syntax.count == 1 else {
            throw failure(.unsupportedSyntax, at: position(of: item), item: "view helper with several statements", alternative: "mark it @ViewBuilder or return one view")
        }
        var expression: ExprSyntax?
        if case .expr(let value) = item.item {
            expression = value
        } else if case .stmt(let statement) = item.item, let returned = statement.as(ReturnStmtSyntax.self)?.expression {
            expression = returned
        }
        guard let expression, !expression.is(IfExprSyntax.self), !expression.is(SwitchExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: position(of: item), item: "view helper that is not a single view expression", alternative: "mark it @ViewBuilder")
        }
        return try viewExpression(expression).expression
    }

    private func viewHelperCall(_ syntax: ExprSyntax) throws -> Expr? {
        let wasReading = isReadingViewHelper
        isReadingViewHelper = true
        defer { isReadingViewHelper = wasReading }
        let value = try expression(syntax)
        return solver.shallow(value.type) == .view ? value : nil
    }

    private func isViewHelperReference(_ syntax: ExprSyntax) -> Bool {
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

    private func helperFunction(of call: Expr) -> FunctionDecl? {
        if case .call(let function, _) = call.kind { return function }
        return nil
    }

    private func isViewHelperName(_ name: String, method: Bool) -> Bool {
        guard name != "body", case .variable(let selfVariable)? = lookup("self"),
              case .structure(let structure) = solver.shallow(selfVariable.type),
              let table = members[ObjectIdentifier(structure)] else {
            return false
        }
        if method { return table.methods[name]?.contains { $0.result == .view } == true }
        return table.computed[name]?.result == .view
    }

    private func isSelfMember(_ resolution: NameLookup) -> Bool {
        if case .selfMember = resolution { return true }
        return false
    }

    private func viewBuilderChildren(_ syntax: CodeBlockItemListSyntax) throws -> [Expr] {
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
        guard node.bindingSpecifier.tokenKind == .keyword(.let) else {
            throw failure(.unsupportedSyntax, at: position(of: node), item: "var in a view builder", alternative: "use let")
        }
        if isBuildingChart {
            throw failure(.unsupportedSyntax, at: position(of: node), item: "declaration in chart content")
        }
        var outerChecks = deferredChecks
        deferredChecks = []
        defer {
            outerChecks.append(contentsOf: deferredChecks)
            deferredChecks = outerChecks
        }
        do {
            try variableDeclaration(node, into: &statements)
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

    private func childrenList(_ children: [Expr], at: Int32) -> Expr {
        if children.count == 1, case .array = solver.shallow(children[0].type) { return children[0] }
        return Expr(.arrayLiteral(children), type: .array(.view), position: at)
    }

    private func enterNestedView(at: Int32) throws {
        viewDepth += 1
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
    }

    private func viewSwitch(_ syntax: SwitchExprSyntax) throws -> Expr {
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

    private func childView(_ structure: StructDecl, _ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard let body = members[ObjectIdentifier(structure)]?.computed["body"], body.result == .view else {
            throw failure(.unsupportedSyntax, at: at, item: "\(structure.name) used as a view")
        }
        let wasBuildingView = isBuildingView
        isBuildingView = true
        defer { isBuildingView = wasBuildingView }
        let instance = try structInitializerCall(structure, call, at: at)
        nextViewSite += 1
        let view = Expr(.call(body, [instance]), type: .view, position: at)
        return Expr(.viewScope(site: nextViewSite, view), type: .view, position: at)
    }

    private func viewExpression(_ syntax: ExprSyntax) throws -> (expression: Expr, concreteType: String?) {
        viewDepth += 1
        defer { viewDepth -= 1 }
        let at = position(of: syntax)
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if isColorViewValue(syntax) {
            let color = try valueExpressionNode(syntax, type: "Color", root: .qualified)
            return (Expr(.view(api: colorViewAPI, arguments: [color]), type: .view, position: at), "Color")
        }
        if let text = try textValueView(syntax) {
            return (Expr(text.kind, type: .view, position: at), textValueType)
        }
        if isColorValueView(syntax) {
            let color = try expression(syntax)
            return (Expr(.view(api: colorViewAPI, arguments: [color]), type: .view, position: at), "Color")
        }
        if isViewHelperReference(syntax), let helper = try viewHelperCall(syntax) {
            if isInsideButton, let function = helperFunction(of: helper) {
                helpersInsideButtons.append((function, at))
            }
            nextViewSite += 1
            return (Expr(.viewScope(site: nextViewSite, helper), type: .view, position: at), nil)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return try modifier(member, call, at: at)
        }
        guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        let name = callee.baseName.text
        if lookup(name) == nil, globalFunctions[name] == nil, let structure = structs[name],
           viewStructs[ObjectIdentifier(structure)] != nil {
            try rejectGlobalShadowedByViewMember(name, at: at)
            return (try childView(structure, call, at: at), childViewTypePrefix + name)
        }
        if lookup(name) != nil || globalFunctions[name] != nil || structs[name] != nil || enums[name] != nil {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) used as a view", alternative: "use a SwiftUI view")
        }
        if name == "ForEach" {
            return (try forEachView(call, at: at), name)
        }
        if name == "List", let first = call.arguments.first, first.label == nil, call.trailingClosure?.signature != nil {
            return (try listOverData(call, at: at), name)
        }
        if name == "Chart", importsCharts, let first = call.arguments.first, first.label == nil {
            throw failure(.unsupportedSyntax, at: at, item: "Chart with data", alternative: "write Chart { ForEach(data, id: \\.field) { item in ... } }")
        }
        let candidates = importedAPIs("\(name).init").filter { !$0.isValueOnly }
        if candidates.contains(where: \.isChartContent) {
            throw failure(.unsupportedSyntax, at: at, item: "chart content \(name) outside a Chart", alternative: "put it inside Chart { }")
        }
        guard !candidates.isEmpty else {
            if chartsTypeNames.contains(name) {
                throw failure(.unknownName, at: at, item: name, alternative: "import Charts")
            }
            throw failure(.unsupportedType, at: at, item: "view \(name)")
        }
        if name == "Button", isInsideButton {
            throw failure(.unsupportedSyntax, at: at, item: "Button inside a Button", alternative: "put the buttons side by side")
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: "\(name) arguments", at: at)
        let wasInsideButton = isInsideButton
        isInsideButton = isInsideButton || name == "Button"
        defer { isInsideButton = wasInsideButton }
        return (try view(api, receiver: nil, values, at: at), name)
    }

    private func missingIDAlternative(_ type: TypeRef, name: String) -> String {
        switch solver.shallow(type) {
        case .structure: "add id: \\.field, or make the type Identifiable"
        case .enumeration(let enumeration) where !enumeration.hasPayloads: "add id: \\.self"
        case .enumeration, .swiftUIValue: "loop over the indices: \(name)(values.indices, id: \\.self)"
        default: "add id: \\.self"
        }
    }

    private func forEachView(_ call: FunctionCallExprSyntax, name: String = "ForEach", at: Int32) throws -> Expr {
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "multiple trailing closures")
        }
        var arguments = Array(call.arguments)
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
        let parameter = parameters.count == 1 ? parameters[0] : "$pair"
        let firstVariable = solver.variableCount
        let (source, elementType, isConstantRange) = try forEachSource(data.expression, name: name, at: at)
        if solver.isLiteralVariable(elementType) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        return try withScope {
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
            if let idArgument {
                id = try forEachID(idArgument.expression, element: element, name: name, at: at)
            } else if isConstantRange {
                id = Expr(.variable(element), type: .int, position: at)
            } else if let identifiable = try identifiableID(of: element, at: at) {
                id = identifiable
            } else {
                throw failure(.unsupportedSyntax, at: at, item: "\(name) without id:", alternative: missingIDAlternative(elementType, name: name))
            }
            if hasBuilderDeclarations(content.statements) {
                throw failure(.unsupportedSyntax, at: at, item: "declaration in \(name) content", alternative: "compute the value in a view helper or the row's child view")
            }
            let body = try viewBuilderChildren(content.statements)
            return Expr(.forEachViews(element: element, source: source, id: id, body: body), type: .view, position: at)
        }
    }

    private func listOverData(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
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

    private func forEachParameters(_ content: ClosureExprSyntax, name owner: String, at: Int32) throws -> [String?] {
        guard let signature = content.signature else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) content without a named parameter", alternative: "write { item in ... }")
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1 || names.count == 2 else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) content signature \(text(of: signature))", alternative: "write { item in ... }")
        }
        return try names.map { name in
            switch name.name.tokenKind {
            case .identifier(let text): return text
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
        let collection = enumeratedPairs(iterated)?.pairs ?? iterated
        guard case .array(let element) = solver.shallow(collection.type) else {
            if solver.isPoisoned(collection.type) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) over \(solver.describe(collection.type))", alternative: "pass an array or a range")
        }
        return (.array(collection), element, false)
    }

    private func isProgramType(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure, .enumeration: true
        default: false
        }
    }

    private func isIntegerLiteral(_ value: Expr) -> Bool {
        if case .integerLiteral = value.kind { return true }
        return false
    }

    private func forEachID(_ syntax: ExprSyntax, element: Variable, name owner: String, at: Int32) throws -> Expr {
        guard let path = syntax.as(KeyPathExprSyntax.self), path.root == nil, path.components.count == 1,
              let component = path.components.first, path.components.first?.period != nil,
              case .property(let property) = component.component, property.declName.argumentNames == nil,
              property.genericArgumentClause == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) id \(text(of: syntax))", alternative: "use id: \\.self or id: \\.field")
        }
        let base = Expr(.variable(element), type: element.type, position: at)
        let name = property.declName.baseName.text
        let id: Expr
        if name == "self", case .enumeration(let enumeration) = solver.shallow(element.type), let index = caseIndex(of: base, in: enumeration) {
            id = index
        } else if name == "self" {
            id = base
        } else if case .enumeration(let enumeration) = solver.shallow(element.type), let getter = enumKeyPathGetter(name, of: enumeration) {
            id = Expr(.call(getter, [base]), type: getter.result, position: at)
        } else if case .structure(let structure) = solver.shallow(element.type),
                  let index = structure.fields.firstIndex(where: { $0.name == name && !$0.isStateBox }) {
            try requireAccess(isPrivate: structure.fields[index].isPrivate, in: element.type, name, at: at)
            id = Expr(.field(base, index), type: structure.fields[index].type, position: at)
        } else if hasMember(name, on: element.type) || !isProgramType(element.type) {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) id \\.\(name), which is not a stored field", alternative: "use id: \\.self or a stored field")
        } else {
            throw failure(.unknownName, at: at, item: "\\.\(name) on \(solver.describe(element.type))")
        }
        let type = solver.shallow(id.type)
        guard type == .int || type == .string else {
            throw failure(.unsupportedType, at: at, item: "\(owner) id of type \(solver.describe(id.type))", alternative: "use an Int or String id")
        }
        return id
    }

    private func enumKeyPathGetter(_ name: String, of enumeration: EnumDecl) -> FunctionDecl? {
        let identifier = ObjectIdentifier(enumeration)
        let isSynthesized = name == "rawValue" && enumRawTypes[identifier] != nil
        let isIdentity = name == "id" && identifiableEnums[identifier] != nil
        guard isSynthesized || isIdentity else { return nil }
        return members[identifier]?.computed[name]
    }

    private func modifier(
        _ member: MemberAccessExprSyntax,
        _ call: FunctionCallExprSyntax,
        at: Int32
    ) throws -> (expression: Expr, concreteType: String?) {
        let name = member.declName.baseName.text
        guard member.declName.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "compound name \(text(of: member.declName))")
        }
        guard let baseSyntax = member.base else {
            throw failure(.unsupportedSyntax, at: at, item: "modifier .\(name) without a view")
        }
        let base = try viewExpression(baseSyntax)
        let isText = base.concreteType == "Text"
        let textCandidates = isText ? importedAPIs("Text.\(name)") : []
        let viewCandidates = importedAPIs("View.\(name)")
        let isOwnMember = base.concreteType
            .flatMap { $0.hasPrefix(childViewTypePrefix) ? structs[String($0.dropFirst(childViewTypePrefix.count))] : nil }
            .map { hasMember(name, on: .structure($0)) } == true
        let shapeCandidates = shapeMemberCandidates(name, receiver: base.concreteType)
        if !shapeCandidates.isEmpty {
            let values = try viewArguments(call, candidates: shapeCandidates)
            let api = try select(shapeCandidates, values, item: "\(name) arguments", at: at)
            return (try view(api, receiver: base.expression, values, at: at), nil)
        }
        let isDeclaredOnReceiver = isOwnMember || base.concreteType.flatMap { swiftUIConcreteMethods[$0] }?.contains(name) == true
        guard !textCandidates.isEmpty || !viewCandidates.isEmpty, name != "init", !isDeclaredOnReceiver else {
            if !isDeclaredOnReceiver, excludedModifierPrefixes.contains(where: name.hasPrefix) {
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "view modifier \(name), which the engine leaves out on purpose for every interpreted view",
                    alternative: "leave it out"
                )
            }
            throw failure(.unsupportedMember, at: at, item: "view modifier \(name)")
        }
        let values = try viewArguments(call, candidates: textCandidates + viewCandidates)
        let api: ViewAPI
        if textCandidates.contains(where: { match($0, values) != nil }) {
            api = try select(textCandidates, values, item: "\(name) arguments", at: at)
        } else {
            api = try select(viewCandidates, values, item: "\(name) arguments", at: at)
        }
        return (try view(api, receiver: base.expression, values, at: at), api.isText ? "Text" : nil)
    }

    private func shapeMemberCandidates(_ name: String, receiver: String?) -> [ViewAPI] {
        guard let receiver, let isInsettable = swiftUIShapeTypes[receiver] else { return [] }
        return importedAPIs("Shape.\(name)") + (isInsettable ? importedAPIs("InsettableShape.\(name)") : [])
    }

    private func staticShapeName(_ syntax: ExprSyntax) -> (name: String, call: FunctionCallExprSyntax?)? {
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil {
            let name = member.declName.baseName.text
            return staticShapeNames.contains(name) ? (name, nil) : nil
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              callee.base == nil, callee.declName.argumentNames == nil, call.trailingClosure == nil else {
            return nil
        }
        let name = callee.declName.baseName.text
        return staticShapeNames.contains(name) ? (name, call) : nil
    }

    private func staticShapeProperty(_ name: String) -> ViewAPI? {
        let candidates = swiftUIShapeTypes.keys.flatMap { importedAPIs("\($0).\(name)") }.filter { $0.isStaticMember && $0.isProperty }
        guard candidates.count == 1, let only = candidates.first, only.isCallable else { return nil }
        return only
    }

    private func staticShape(_ syntax: ExprSyntax, at: Int32) throws -> (expression: Expr, concreteType: String?)? {
        guard let (name, call) = staticShapeName(syntax) else { return nil }
        let candidates = swiftUIShapeTypes.keys.sorted().flatMap { importedAPIs("\($0).\(name)") }
            .filter { $0.isStaticMember && $0.isProperty == (call == nil) }
        guard let call else {
            guard candidates.count == 1, let only = candidates.first, only.isCallable else {
                throw failure(.unsupportedMember, at: at, item: "shape .\(name)")
            }
            return (Expr(.view(api: only.id, arguments: []), type: .view, position: at), only.owner)
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: ".\(name) arguments", at: at)
        return (try view(api, receiver: nil, values, at: at), api.owner)
    }

    private func isShapeExpression(_ syntax: ExprSyntax) -> Bool {
        if staticShapeName(syntax)?.call != nil { return true }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let reference = call.calledExpression.as(DeclReferenceExprSyntax.self),
              reference.argumentNames == nil else {
            return false
        }
        let name = reference.baseName.text
        return swiftUIShapeTypes[name] != nil && isUnshadowedTypeName(name)
    }

    private func shapeArgument(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        try shapeArgument(syntax, insettable: false, at: at)
    }

    private func shapeArgument(_ syntax: ExprSyntax, insettable: Bool, at: Int32) throws -> Expr {
        let resolved = try staticShape(syntax, at: at) ?? viewExpression(syntax)
        if insettable, let type = resolved.concreteType, swiftUIShapeTypes[type] != true {
            throw failure(.unsupportedMember, at: at, item: "shape \(text(of: syntax)), which is not insettable")
        }
        guard let type = resolved.concreteType, swiftUIShapeTypes[type] != nil else {
            throw failure(.unsupportedMember, at: at, item: "shape \(text(of: syntax))", alternative: "pass a shape such as Circle() or RoundedRectangle(cornerRadius: 8)")
        }
        return resolved.expression
    }

    private func probeShape(_ syntax: ExprSyntax, insettable: Bool = false) -> Bool {
        let key = ValueProbeKey(id: syntax.id, type: insettable ? "InsettableShape" : "Shape", root: .any)
        if let known = valueProbeResults[key] { return known }
        let solverMark = solver.mark()
        let diagnosticCount = diagnostics.count
        let checkCount = deferredChecks.count
        let functionCount = allFunctions.count
        let captures = currentFunction.captures
        let wasProbing = isProbingValues
        isProbingValues = true
        defer {
            solver.rollback(to: solverMark)
            diagnostics.removeSubrange(diagnosticCount...)
            deferredChecks.removeSubrange(min(checkCount, deferredChecks.count)...)
            allFunctions.removeSubrange(functionCount...)
            currentFunction.captures = captures
            isProbingValues = wasProbing
        }
        let result = (try? shapeArgument(syntax, insettable: insettable, at: position(of: syntax))) != nil
        valueProbeResults[key] = result
        return result
    }

    private func viewArguments(_ call: FunctionCallExprSyntax, candidates: [ViewAPI]) throws -> [ViewCallArgument] {
        if !call.additionalTrailingClosures.isEmpty, call.trailingClosure == nil {
            throw failure(.unsupportedSyntax, at: position(of: call), item: "labeled trailing closures without a first one")
        }
        let hasLocalizedOverload = candidates.contains { api in api.parameters.contains { $0.kind == .localizedKey || $0.kind == .localizedResource } }
        let takesRange = candidates.contains { api in api.parameters.contains { $0.kind == .intRange || $0.kind == .doubleRange } }
        let outerContext = viewArgumentContext
        defer { viewArgumentContext = outerContext }
        let owner = call.calledExpression.as(MemberAccessExprSyntax.self).map { ".\($0.declName.baseName.text)" }
            ?? text(of: call.calledExpression)
        var values = try call.arguments.map { argument in
            viewArgumentContext = (owner, argument.label?.text)
            return ViewCallArgument(
                label: argument.label?.text,
                syntax: argument.expression,
                value: try classify(argument.expression, hasLocalizedOverload: hasLocalizedOverload, takesRange: takesRange)
            )
        }
        if let closure = call.trailingClosure {
            values.append(ViewCallArgument(label: nil, syntax: ExprSyntax(closure), value: .closure(closure), isTrailing: true))
        }
        for extra in call.additionalTrailingClosures {
            values.append(ViewCallArgument(label: extra.label.text, syntax: ExprSyntax(extra.closure), value: .closure(extra.closure)))
        }
        return values
    }

    private func classify(_ syntax: ExprSyntax, hasLocalizedOverload: Bool, takesRange: Bool) throws -> ViewCallValue {
        let at = position(of: syntax)
        if let literal = syntax.as(StringLiteralExprSyntax.self) {
            if literal.segments.contains(where: { $0.as(ExpressionSegmentSyntax.self) != nil }) {
                return .interpolatedLiteral
            }
            return .stringLiteral
        }
        let number = negatedOperand(of: syntax) ?? syntax
        if number.is(IntegerLiteralExprSyntax.self) { return .integerLiteral }
        if number.is(FloatLiteralExprSyntax.self) { return .floatLiteral }
        if syntax.is(BooleanLiteralExprSyntax.self) { return .booleanLiteral }
        if syntax.is(NilLiteralExprSyntax.self) { return .unbridged }
        if let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
           callee.base == nil {
            if callee.declName.baseName.text == "value", callee.declName.argumentNames == nil, call.trailingClosure == nil,
               call.arguments.count == 2, call.arguments.allSatisfy({ $0.label == nil }),
               let label = call.arguments.first?.expression, let value = call.arguments.last?.expression {
                return .plottable(label: label, value: value)
            }
            if staticShapeName(syntax) != nil { return .shapeExpression(syntax) }
            return isValueExpressionShape(syntax) ? .valueExpression(syntax) : .unbridged
        }
        if let closure = syntax.as(ClosureExprSyntax.self) { return .closure(closure) }
        if let member = syntax.as(MemberAccessExprSyntax.self), isInfinity(member) { return .unboundedNumber }
        if let member = syntax.as(MemberAccessExprSyntax.self), let value = valueMember(member) { return value }
        if let choice = try valueChoice(syntax) { return choice }
        if isShapeExpression(syntax) { return .shapeExpression(syntax) }
        if isValueExpressionShape(syntax) { return .valueExpression(syntax) }
        if takesRange, let range = try closedRangeSyntax(syntax) { return .closedRange(range) }
        if hasLocalizedOverload, !isPlainStringValue(syntax) {
            throw failure(.unsupportedSyntax, at: at, item: "view argument \(text(of: syntax))", alternative: "pass a string literal or a variable")
        }
        return .resolved(try expression(syntax))
    }

    private func valueMember(_ member: MemberAccessExprSyntax) -> ViewCallValue? {
        let name = member.declName.baseName.text
        guard member.declName.argumentNames == nil else { return .unbridged }
        guard let base = member.base else { return .valueMember(base: nil, name: name) }
        let baseName = text(of: base)
        let root = baseName.split(separator: ".").first.map(String.init) ?? baseName
        guard swiftUIValues[baseName] != nil, !isShapeStyle(baseName), structs[root] == nil, enums[root] == nil,
              globalFunctions[root] == nil, lookup(root) == nil else {
            return nil
        }
        return .valueMember(base: baseName, name: name)
    }

    private func isColorViewValue(_ syntax: ExprSyntax) -> Bool {
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "Color" {
            return isUnshadowedTypeName("Color")
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              let base = callee.base, !base.is(DeclReferenceExprSyntax.self), isUnshadowedTypeName("Color"),
              isValueExpressionShape(syntax) else {
            return false
        }
        let name = callee.declName.baseName.text
        guard importedAPIs("Color.\(name)").contains(where: { $0.hasReceiver }) else { return false }
        return probeValueExpression(syntax, parameter: ViewAPIParameter(label: nil, kind: .value, hasDefault: false, valueType: colorStyleType, group: nil))
    }

    func firstClassValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        guard importsSwiftUI, let type = firstClassValueType(of: syntax, expected: expected) else { return nil }
        return firstClassValue(try valueExpressionNode(syntax, type: type, root: .any), type: type)
    }

    func textValue(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, viewArgumentContext == nil, syntax.is(FunctionCallExprSyntax.self), case .named(let name)? = valueRoot(of: syntax),
              name == textValueType, isUnshadowedTypeName(name) else {
            return nil
        }
        let resolved = try viewExpression(syntax)
        guard resolved.concreteType == textValueType else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(text(of: syntax)) is a view, not Text", alternative: "use only Text's own modifiers, such as bold() or foregroundStyle(_:)")
        }
        return Expr(resolved.expression.kind, type: .swiftUIValue(textValueType), position: resolved.expression.position)
    }

    func firstClassValueMethod(_ member: MemberAccessExprSyntax, receiver: Expr, type: String) throws -> Expr {
        guard viewDepth + methodChainLength(member) <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: position(of: member), item: "view expression is nested too deeply")
        }
        let name = member.declName.baseName.text
        let item = "\(type).\(name) arguments"
        guard let call = member.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == ExprSyntax(member).id else {
            throw failure(.unsupportedMember, at: position(of: member), item: "\(type).\(name)")
        }
        let candidates = type == textValueType
            ? importedAPIs("Text.\(name)").filter { $0.isText && $0.name != "init" }
            : importedAPIs("\(type).\(name)").filter { $0.valueType == type && $0.hasReceiver }
        guard !candidates.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: member), item: "\(type).\(name)")
        }
        return firstClassValue(try valueCall(call, candidates, receiver: receiver, item: item), type: type)
    }

    private func firstClassValue(_ value: Expr, type: String) -> Expr {
        if case .integerLiteral = value.kind {
            return Expr(.view(api: staticValueAPI, arguments: [value]), type: .swiftUIValue(type), position: value.position)
        }
        return Expr(value.kind, type: .swiftUIValue(type), position: value.position)
    }

    private func firstClassValueType(of syntax: ExprSyntax, expected: TypeRef?) -> String? {
        switch valueRoot(of: syntax) {
        case .implicit(let name)?:
            if isOptionalCaseName(name), case .optional? = expected.map({ solver.shallow($0) }) { return nil }
            var type = expected.map { solver.shallow($0) }
            while case .optional(let wrapped)? = type {
                type = solver.shallow(wrapped)
            }
            guard case .swiftUIValue(let name)? = type else { return nil }
            return name
        case .named(let name)?:
            return firstClassValueTypes.contains(name) && isUnshadowedTypeName(name) ? name : nil
        case nil:
            return nil
        }
    }

    private func methodChainLength(_ member: MemberAccessExprSyntax) -> Int {
        var length = 1
        var current = member.base
        while let call = current?.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self) {
            length += 1
            current = callee.base
        }
        return length
    }

    private func isProgramValueCall(_ syntax: ExprSyntax) -> Bool {
        guard case .named(let name)? = valueRoot(of: syntax) else { return false }
        if let structure = structs[name], lookup(name) == nil { return viewStructs[ObjectIdentifier(structure)] == nil }
        return lookup(name) != nil || globalFunctions[name] != nil
    }

    private func isColorMethodCall(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              callee.base != nil else {
            return false
        }
        return importedAPIs("Color.\(callee.declName.baseName.text)").contains { $0.valueType == "Color" && $0.hasReceiver }
    }

    private func valueRoot(of syntax: ExprSyntax) -> ValueRoot? {
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                current = call.calledExpression
            } else if let member = current.as(MemberAccessExprSyntax.self) {
                guard let base = member.base else { return .implicit(member.declName.baseName.text) }
                current = base
            } else if let reference = current.as(DeclReferenceExprSyntax.self) {
                return .named(reference.baseName.text)
            } else {
                return nil
            }
        }
    }

    private func textValueView(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, !syntax.is(FunctionCallExprSyntax.self) || !(valueRoot(of: syntax).map { root in
            if case .named(let name) = root, lookup(name) == nil {
                if let structure = structs[name] {
                    let table = members[ObjectIdentifier(structure)]
                    return viewStructs[ObjectIdentifier(structure)] != nil && table?.staticProperties.isEmpty != false && table?.staticMethods.isEmpty != false
                }
                return globalFunctions[name] == nil && enums[name] == nil
            }
            if case .named = root { return false }
            return true
        } ?? true) else {
            return nil
        }
        let isText = probes {
            let value = try expression(syntax)
            guard solver.shallow(value.type) == .swiftUIValue(textValueType) else { throw ResolveAbort() }
            return value
        }
        return isText ? try expression(syntax) : nil
    }

    private func isColorValueView(_ syntax: ExprSyntax) -> Bool {
        guard importsSwiftUI, !syntax.is(FunctionCallExprSyntax.self) || isColorMethodCall(syntax) || isProgramValueCall(syntax) else {
            return false
        }
        return probes {
            let value = try expression(syntax)
            guard solver.shallow(value.type) == .swiftUIValue("Color") else { throw ResolveAbort() }
            return value
        }
    }

    private func isUnshadowedTypeName(_ name: String) -> Bool {
        lookup(name) == nil && structs[name] == nil && enums[name] == nil && globalFunctions[name] == nil
    }

    private func isValueExpressionShape(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else {
            return false
        }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return isComputedValueTypeName(reference.baseName.text)
        }
        guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self) else { return false }
        guard let base = callee.base else { return true }
        if let reference = base.as(DeclReferenceExprSyntax.self) {
            return isComputedValueTypeName(reference.baseName.text)
        }
        if let member = base.as(MemberAccessExprSyntax.self) {
            guard let root = member.base else { return true }
            return root.as(DeclReferenceExprSyntax.self).map { isComputedValueTypeName($0.baseName.text) } == true
        }
        return isValueExpressionShape(base)
    }

    private func accepts(_ valueType: String?, _ type: String) -> Bool {
        valueType == type || (type == "Color" && isShapeStyle(valueType))
    }

    private func isComputedValueTypeName(_ name: String) -> Bool {
        computedValueTypes.contains(name) && isUnshadowedTypeName(name)
    }

    private func computedValueRule(_ parameter: ViewAPIParameter) -> (type: String, root: ComputedRoot)? {
        guard let valueType = parameter.valueType else { return nil }
        if computedValueTypes.contains(valueType) { return (valueType, .any) }
        switch valueType {
        case shapeStyleType, shapeStyleColorType: return ("Color", .colorStyle)
        case colorStyleType: return ("Color", .qualified)
        default: return nil
        }
    }

    private func probeValueExpression(_ syntax: ExprSyntax, parameter: ViewAPIParameter) -> Bool {
        guard let rule = computedValueRule(parameter) else { return false }
        let key = ValueProbeKey(id: syntax.id, type: rule.type, root: rule.root)
        if let known = valueProbeResults[key] { return known }
        let result = runValueProbe(syntax, rule: rule)
        valueProbeResults[key] = result
        return result
    }

    private func runValueProbe(_ syntax: ExprSyntax, rule: (type: String, root: ComputedRoot)) -> Bool {
        probes { try valueExpressionNode(syntax, type: rule.type, root: rule.root) }
    }

    private func probeRange(_ syntax: SequenceExprSyntax, of type: TypeRef) -> Bool {
        probes { try closedRangeNode(syntax, of: type) }
    }

    private func closedRangeSyntax(_ syntax: ExprSyntax) throws -> SequenceExprSyntax? {
        guard let sequence = syntax.as(SequenceExprSyntax.self) ?? parenthesizedSequence(syntax),
              case .binary(let name, _, _, _) = try fold(sequence) else {
            return nil
        }
        if name == "..<" {
            throw failure(
                .unsupportedSyntax,
                at: position(of: syntax),
                item: "half-open range \(text(of: syntax)) as a view argument",
                alternative: "write a closed range, such as 0...1"
            )
        }
        return name == "..." ? sequence : nil
    }

    private func closedRangeNode(_ syntax: SequenceExprSyntax, of type: TypeRef) throws -> Expr {
        let at = position(of: syntax)
        guard case .binary("...", let left, let right, _) = try fold(syntax) else {
            throw failure(.unsupportedSyntax, at: at, item: "range \(text(of: syntax))")
        }
        let bounds = try [left, right].map { bound in
            let position = bound.position(using: self)
            let value = try coerceResolved(try resolveFolded(bound, expected: type), to: type, at: position)
            if !isProbingValues, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: position, item: "view number \(number) is beyond the limit of 1e9")
            }
            return value
        }
        return Expr(.view(api: closedRangeAPI, arguments: bounds), type: .view, position: at)
    }

    private func probes(_ body: () throws -> Expr) -> Bool {
        let solverMark = solver.mark()
        let diagnosticCount = diagnostics.count
        let checkCount = deferredChecks.count
        let functionCount = allFunctions.count
        let captures = currentFunction.captures
        let wasProbing = isProbingValues
        isProbingValues = true
        defer {
            solver.rollback(to: solverMark)
            diagnostics.removeSubrange(diagnosticCount...)
            deferredChecks.removeSubrange(min(checkCount, deferredChecks.count)...)
            allFunctions.removeSubrange(functionCount...)
            currentFunction.captures = captures
            isProbingValues = wasProbing
        }
        return (try? body()) != nil
    }

    private func valueExpressionNode(_ syntax: ExprSyntax, type: String, root: ComputedRoot) throws -> Expr {
        let at = position(of: syntax)
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil {
            let name = member.declName.baseName.text
            if let base = member.base {
                guard text(of: base) == type, isUnshadowedTypeName(type) else {
                    throw failure(.unsupportedMember, at: at, item: "value \(text(of: member))")
                }
            } else {
                guard root.allowsImplicit(name) else {
                    throw failure(.unsupportedMember, at: at, item: "value .\(name) here", alternative: "write \(type).\(name)")
                }
            }
            guard let index = swiftUIValues[type]?.firstIndex(of: name) else {
                throw failure(.unsupportedMember, at: at, item: "value \(type).\(name)")
            }
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedMember, at: at, item: "value \(text(of: syntax))")
        }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self), reference.baseName.text == type,
           reference.argumentNames == nil {
            let candidates = importedAPIs("\(type).init").filter { $0.valueType == type }
            return try valueCall(call, candidates, receiver: nil, item: "\(type) arguments")
        }
        guard let callee = call.calledExpression.as(MemberAccessExprSyntax.self), callee.declName.argumentNames == nil else {
            throw failure(.unsupportedMember, at: at, item: "value \(text(of: syntax))")
        }
        let name = callee.declName.baseName.text
        let item = "\(type).\(name) arguments"
        if let base = callee.base, !(base.as(DeclReferenceExprSyntax.self)?.baseName.text == type && isUnshadowedTypeName(type)) {
            let receiver = try valueExpressionNode(base, type: type, root: root)
            let candidates = importedAPIs("\(type).\(name)").filter { $0.valueType == type && $0.hasReceiver }
            return try valueCall(call, candidates, receiver: receiver, item: item)
        }
        if callee.base == nil, root != .any {
            throw failure(.unsupportedMember, at: at, item: "value .\(name) here", alternative: "write \(type).\(name)")
        }
        let candidates = importedAPIs("\(type).\(name)").filter { $0.valueType == type && !$0.hasReceiver }
        return try valueCall(call, candidates, receiver: nil, item: item)
    }

    private func valueCall(_ call: FunctionCallExprSyntax, _ candidates: [ViewAPI], receiver: Expr?, item: String) throws -> Expr {
        let at = position(of: call)
        guard !candidates.isEmpty else {
            throw failure(.unsupportedMember, at: at, item: item)
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: item, at: at)
        return try view(api, receiver: receiver, values, at: at)
    }

    private func isInfinity(_ member: MemberAccessExprSyntax) -> Bool {
        guard member.declName.baseName.text == "infinity", member.declName.argumentNames == nil else { return false }
        guard let base = member.base else { return true }
        let name = text(of: base)
        return (name == "CGFloat" || name == "Double") && lookup(name) == nil && structs[name] == nil
            && enums[name] == nil && globalFunctions[name] == nil
    }

    private func valueChoice(_ syntax: ExprSyntax) throws -> ViewCallValue? {
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
            return try valueChoice(only.expression)
        }
        guard let sequence = syntax.as(SequenceExprSyntax.self),
              sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }),
              case .ternary(let condition, let then, let otherwise) = try fold(sequence) else {
            return nil
        }
        return try valueChoice(condition: condition, then: .leaf(then), otherwise: otherwise)
    }

    private func valueChoice(condition: FoldedExpr, then: FoldedExpr, otherwise: FoldedExpr) throws -> ViewCallValue? {
        guard let first = try choiceBranch(then), let second = try choiceBranch(otherwise) else { return nil }
        return .valueChoice(condition: condition, first, second)
    }

    private func choiceBranch(_ branch: FoldedExpr) throws -> ViewCallValue? {
        switch branch {
        case .leaf(let syntax):
            var inner = syntax
            while let tuple = inner.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
                inner = only.expression
            }
            if let member = inner.as(MemberAccessExprSyntax.self), let value = valueMember(member), case .valueMember = value {
                return value
            }
            return try valueChoice(inner)
        case .ternary(let condition, let then, let otherwise):
            return try valueChoice(condition: condition, then: .leaf(then), otherwise: otherwise)
        default:
            return nil
        }
    }

    private func negatedOperand(of syntax: ExprSyntax) -> ExprSyntax? {
        guard let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "-" else { return nil }
        return prefix.expression
    }

    private func isPlainStringValue(_ value: ExprSyntax) -> Bool {
        if let call = value.as(FunctionCallExprSyntax.self) {
            return call.calledExpression.is(DeclReferenceExprSyntax.self) || call.calledExpression.is(MemberAccessExprSyntax.self)
        }
        return value.is(DeclReferenceExprSyntax.self) || value.is(MemberAccessExprSyntax.self)
    }

    private func bound(_ api: ViewAPI, _ values: [ViewCallArgument]) -> [ViewCallArgument?]? {
        var remaining = values[...]
        var result: [ViewCallArgument?] = []
        for parameter in api.parameters {
            let next = remaining.first
            if let next, next.isTrailing,
               parameter.kind == .viewBuilder || parameter.kind == .chartBuilder || parameter.kind == .unsupportedBuilder
                || parameter.kind == .action {
                result.append(next)
                remaining = remaining.dropFirst()
            } else if let next, !next.isTrailing, next.label == parameter.label {
                result.append(next)
                remaining = remaining.dropFirst()
            } else if parameter.hasDefault {
                result.append(nil)
            } else {
                return nil
            }
        }
        return remaining.isEmpty ? result : nil
    }

    private func valueIndex(_ parameter: ViewAPIParameter, base: String?, name: String) -> Int? {
        guard let type = parameter.valueType, let names = swiftUIValues[type] else { return nil }
        if type == shapeStyleType || type == colorStyleType {
            switch base {
            case nil: return type == shapeStyleType ? names.firstIndex(of: name) : nil
            case "Color": return names.firstIndex(of: "Color.\(name)")
            default: return nil
            }
        }
        guard let index = names.firstIndex(of: name) else { return nil }
        guard let base else { return index }
        return base == type || (type == shapeStyleColorType && base == "Color") ? index : nil
    }

    private func score(_ parameter: ViewAPIParameter, _ value: ViewCallValue) -> Int? {
        switch (parameter.kind, value) {
        case (.value, .valueChoice):
            return scoreChoice(parameter, unifiedStyle(value, valueType: parameter.valueType) ?? value)
        case (.styleValue, .valueMember(nil, let name)):
            return valueIndex(parameter, base: nil, name: unbackticked(name)) != nil ? 3 : nil
        case (.value, .valueMember(let base, let name)):
            if valueIndex(parameter, base: base, name: name) != nil { return 3 }
            return parameter.valueType == shapeStyleColorType && base == nil ? 0 : nil
        case (.shape, .shapeExpression(let syntax)):
            return probeShape(syntax) ? 2 : nil
        case (.insettableShape, .shapeExpression(let syntax)):
            return probeShape(syntax, insettable: true) ? 3 : nil
        case (.shape, .valueMember(nil, let name)):
            return staticShapeProperty(name) != nil ? 2 : nil
        case (.insettableShape, .valueMember(nil, let name)):
            return staticShapeProperty(name).map { swiftUIShapeTypes[$0.owner] == true } == true ? 3 : nil
        case (.value, .valueExpression(let syntax)):
            return probeValueExpression(syntax, parameter: parameter) ? 2 : nil
        case (.value, .resolved(let value)):
            guard case .swiftUIValue(let type) = solver.shallow(value.type) else { return nil }
            return accepts(parameter.valueType, type) ? 2 : nil
        case (.cgFloat, .unboundedNumber), (.double, .unboundedNumber):
            return parameter.label.map(unboundedParameterLabels.contains) == true ? 2 : nil
        case (.unsupportedBuilder, .closure): return 0
        case (.unsupportedGeneric, .closure): return nil
        case (.unsupportedGeneric, _): return 0
        case (.localizedKey, .stringLiteral), (.localizedKey, .interpolatedLiteral): return 3
        case (.localizedResource, .stringLiteral), (.localizedResource, .interpolatedLiteral): return 1
        case (.localizedKey, .resolved(let value)): return solver.shallow(value.type) == localizedKeyType ? 3 : nil
        case (.localizedResource, .resolved(let value)): return solver.shallow(value.type) == localizedResourceType ? 3 : nil
        case (.string, .interpolatedLiteral): return 2
        case (.action, .closure(let closure)): return closure.signature == nil ? 2 : nil
        case (.action, .resolved(let value)):
            if case .variable(let variable) = value.kind, nonEscapingParameters.contains(ObjectIdentifier(variable)) { return nil }
            guard case .function(let parameters, let result) = solver.shallow(value.type), parameters.isEmpty else { return nil }
            return solver.shallow(result) == .void ? 2 : nil
        case (.string, .stringLiteral): return 2
        case (.int, .integerLiteral): return 3
        case (.double, .integerLiteral), (.cgFloat, .integerLiteral), (.double, .floatLiteral), (.cgFloat, .floatLiteral): return 2
        case (.bool, .booleanLiteral): return 2
        case (.viewBuilder, .closure(let closure)), (.chartBuilder, .closure(let closure)): return closure.signature == nil ? 2 : nil
        case (.plottable, .plottable): return 2
        case (.string, .resolved(let value)): return solver.shallow(value.type) == .string ? 2 : nil
        case (.double, .resolved(let value)), (.cgFloat, .resolved(let value)):
            return solver.shallow(value.type) == .double || solver.isLiteralVariable(value.type) ? 2 : nil
        case (.int, .resolved(let value)):
            return solver.shallow(value.type) == .int || solver.isIntegerLiteralVariable(value.type) ? 2 : nil
        case (.bool, .resolved(let value)): return solver.shallow(value.type) == .bool ? 2 : nil
        case (.intRange, .closedRange(let syntax)): return probeRange(syntax, of: .int) ? 2 : nil
        case (.doubleRange, .closedRange(let syntax)): return probeRange(syntax, of: .double) ? 2 : nil
        case (.intBinding, .resolved(let value)): return isBinding(value, of: .int) ? 2 : nil
        case (.doubleBinding, .resolved(let value)): return isBinding(value, of: .double) ? 2 : nil
        case (.boolBinding, .resolved(let value)): return isBinding(value, of: .bool) ? 2 : nil
        case (.stringBinding, .resolved(let value)): return isBinding(value, of: .string) ? 2 : nil
        default: return nil
        }
    }

    private func isBinding(_ value: Expr, of type: TypeRef) -> Bool {
        guard case .stateBox(let wrapped) = solver.shallow(value.type) else { return false }
        return solver.shallow(wrapped) == type
    }

    private func match(_ api: ViewAPI, _ values: [ViewCallArgument]) -> (score: Int, isBlocked: Bool)? {
        guard let arguments = bound(api, values) else { return nil }
        let takesUnboundedNumbers = api.owner == "View" && api.name == "frame"
        if !takesUnboundedNumbers, arguments.contains(where: { if case .unboundedNumber? = $0?.value { true } else { false } }) {
            return nil
        }
        var total = 0
        var isBlocked = false
        for (parameter, argument) in zip(api.parameters, arguments) {
            guard let argument else { continue }
            guard let points = score(parameter, argument.value) else { return nil }
            total += points
            isBlocked = isBlocked || parameter.kind == .unsupportedGeneric || parameter.kind == .unsupportedBuilder || points == 0
        }
        return (total, isBlocked || !api.isCallable)
    }

    private func bestMatch(_ candidates: [ViewAPI], _ values: [ViewCallArgument]) -> ViewAPI? {
        let allMatches = candidates.compactMap { api in match(api, values).map { (api: api, match: $0) } }
        let favored = allMatches.filter { !$0.api.isDisfavored }
        let matches = favored.isEmpty ? allMatches : favored
        guard !matches.contains(where: \.match.isBlocked) else { return nil }
        let best = matches.map(\.match.score).max()
        let top = matches.filter { $0.match.score == best }
        let fewestParameters = top.map(\.api.parameters.count).min()
        let closest = top.filter { $0.api.parameters.count == fewestParameters }
        return closest.count == 1 ? closest[0].api : nil
    }

    private func select(_ candidates: [ViewAPI], _ values: [ViewCallArgument], item: String, at: Int32) throws -> ViewAPI {
        guard let api = bestMatch(candidates, values) else {
            if let unknown = unknownStyle(candidates, values) {
                throw failure(unknown.code, at: unknown.position, item: unknown.item, alternative: unknown.alternative)
            }
            throw failure(.unsupportedMember, at: at, item: item)
        }
        return api
    }

    private func unknownStyle(_ candidates: [ViewAPI], _ values: [ViewCallArgument]) -> (code: DiagnosticCode, position: Int32, item: String, alternative: String)? {
        let styles = candidates.compactMap { api in api.parameters.first { $0.kind == .styleValue }?.valueType }
        guard let style = styles.first, styles.count == candidates.count, let names = swiftUIValues[style],
              values.count == 1, let argument = values.first, argument.label == nil, !argument.isTrailing else {
            return nil
        }
        if case .valueMember(nil, let name) = argument.value, names.contains(unbackticked(name)) {
            return nil
        }
        let choices = names.map { ".\($0)" }.joined(separator: ", ")
        return (.unsupportedMember, position(of: argument.syntax), "style \(text(of: argument.syntax))", "use one of \(choices)")
    }

    private func view(_ api: ViewAPI, receiver: Expr?, _ values: [ViewCallArgument], at: Int32) throws -> Expr {
        var arguments: [Expr?] = receiver.map { [$0] } ?? []
        var groupOrder: [String] = []
        var groups: [String: [(label: String?, value: Expr)]] = [:]
        for (parameter, argument) in zip(api.parameters, bound(api, values) ?? []) {
            let value = try argument.map { try viewArgument($0, parameter: parameter, at: at) }
            if let group = parameter.group, let value {
                if groups[group] == nil { groupOrder.append(group) }
                groups[group, default: []].append((parameter.label, value))
            }
            arguments.append(value)
        }
        for group in groupOrder {
            try unifyPlotted(groups[group] ?? [], group: group, at: at)
        }
        return Expr(.view(api: api.id, arguments: arguments), type: .view, position: at)
    }

    private func unifyPlotted(_ members: [(label: String?, value: Expr)], group: String, at: Int32) throws {
        let types = members.compactMap { plottedType($0.value) }
        guard let first = types.first, types.contains(where: { $0 != first }) else { return }
        let promotable = members.allSatisfy { member in
            plottedType(member.value) == .double || plottedLiteral(member.value) != nil
        }
        if let computed = members.first(where: { plottedType($0.value) == .int && isLiteralArithmetic($0.value) && plottedLiteral($0.value) == nil }),
           members.contains(where: { plottedType($0.value) == .double }) {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(computed.label ?? "value") computed from integer literals beside a Double",
                alternative: "write it as a Double literal"
            )
        }
        if promotable {
            for member in members {
                promotePlottedLiteral(member.value)
            }
            return
        }
        let mismatched = members.first { plottedType($0.value) != first }?.label ?? "value"
        throw failure(
            .typeMismatch,
            at: at,
            item: "\(mismatched) must have the same type as the other \(group) values",
            alternative: "plot \(solver.describe(first)) values"
        )
    }

    private func isLiteralArithmetic(_ value: Expr) -> Bool {
        guard case .view(plottableAPI, let parts) = value.kind, parts.count == 3, let plotted = parts[2] else { return false }
        return isBuiltFromLiterals(plotted)
    }

    private func isBuiltFromLiterals(_ value: Expr) -> Bool {
        switch value.kind {
        case .integerLiteral, .floatLiteral: true
        case .negate(let operand): isBuiltFromLiterals(operand)
        case .arithmetic(.remainder, _, _): false
        case .arithmetic(_, let left, let right): isBuiltFromLiterals(left) && isBuiltFromLiterals(right)
        default: false
        }
    }

    private func plottedLiteral(_ value: Expr) -> Expr? {
        guard case .view(plottableAPI, let parts) = value.kind, parts.count == 3, let plotted = parts[2] else { return nil }
        if case .integerLiteral = plotted.kind { return plotted }
        if case .negate(let operand) = plotted.kind, case .integerLiteral = operand.kind { return plotted }
        return nil
    }

    private func promotePlottedLiteral(_ value: Expr) {
        guard let plotted = plottedLiteral(value), let number = literalNumber(plotted) else { return }
        plotted.kind = .floatLiteral(number)
        plotted.type = .double
    }

    private func plottedType(_ value: Expr) -> TypeRef? {
        guard case .view(plottableAPI, let parts) = value.kind, parts.count == 3, let plotted = parts[2] else { return nil }
        return solver.shallow(plotted.type)
    }

    private func plottableArgument(label: ExprSyntax, value: ExprSyntax, at: Int32) throws -> Expr {
        if case .named(textValueType)? = valueRoot(of: label), label.is(FunctionCallExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: label), item: "Text as a chart label", alternative: "use a string literal or a String variable")
        }
        let labelAt = position(of: label)
        let labelKind: Int
        let labelValue: Expr
        if let literal = label.as(StringLiteralExprSyntax.self) {
            if literal.segments.contains(where: { $0.is(ExpressionSegmentSyntax.self) }) {
                throw failure(.unsupportedSyntax, at: labelAt, item: "interpolated chart label", alternative: "use a string literal or a String variable")
            }
            labelKind = 0
            labelValue = try expression(label, expected: .string)
        } else {
            guard isPlainStringValue(label) else {
                throw failure(.unsupportedSyntax, at: labelAt, item: "chart label \(text(of: label))", alternative: "use a string literal or a String variable")
            }
            labelKind = 1
            labelValue = try coerce(try expression(label, expected: .string), to: .string, syntax: label)
        }
        let firstVariable = solver.variableCount
        let plotted = try expression(value)
        if solver.isLiteralVariable(plotted.type) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        switch solver.shallow(plotted.type) {
        case .int, .double, .string:
            break
        default:
            if solver.isPoisoned(plotted.type) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: value),
                item: "chart value of type \(solver.describe(plotted.type))",
                alternative: "plot an Int, Double or String"
            )
        }
        if let number = literalNumber(plotted), !(abs(number) <= maximumViewNumber) {
            throw failure(.wrongArguments, at: position(of: value), item: "view number \(text(of: value)) is beyond the limit of 1e9")
        }
        let kind = Expr(.integerLiteral(labelKind, Double(labelKind)), type: .int, position: labelAt)
        return Expr(.view(api: plottableAPI, arguments: [kind, labelValue, plotted]), type: .view, position: at)
    }

    private func chartContentExpression(_ syntax: ExprSyntax) throws -> Expr {
        viewDepth += 1
        defer { viewDepth -= 1 }
        let at = position(of: syntax)
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a Chart")
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            let name = member.declName.baseName.text
            guard member.declName.argumentNames == nil, let baseSyntax = member.base else {
                throw failure(.unsupportedSyntax, at: at, item: "chart modifier \(text(of: member))")
            }
            let base = try chartContentExpression(baseSyntax)
            let candidates = importedAPIs("ChartContent.\(name)")
            guard !candidates.isEmpty else {
                throw failure(.unsupportedMember, at: at, item: "chart modifier \(name)")
            }
            let values = try viewArguments(call, candidates: candidates)
            let api = try select(candidates, values, item: "\(name) arguments", at: at)
            return try view(api, receiver: base, values, at: at)
        }
        guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a Chart")
        }
        let name = callee.baseName.text
        if lookup(name) != nil || globalFunctions[name] != nil || structs[name] != nil || enums[name] != nil {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) used as chart content", alternative: "use a mark such as BarMark")
        }
        if name == "ForEach" {
            return try forEachView(call, at: at)
        }
        let candidates = importedAPIs("\(name).init").filter(\.isChartContent)
        guard !candidates.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) inside a Chart", alternative: "use a mark such as BarMark")
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: "\(name) arguments", at: at)
        return try view(api, receiver: nil, values, at: at)
    }

    private func viewArgument(_ argument: ViewCallArgument, parameter: ViewAPIParameter, at: Int32) throws -> Expr {
        let kind = parameter.kind
        switch argument.value {
        case .unboundedNumber:
            return Expr(.view(api: unboundedNumberAPI, arguments: []), type: .view, position: at)
        case .shapeExpression(let syntax):
            return try shapeArgument(syntax, insettable: kind == .insettableShape, at: at)
        case .valueMember(nil, _) where kind == .shape || kind == .insettableShape:
            return try shapeArgument(argument.syntax, insettable: kind == .insettableShape, at: at)
        case .valueExpression(let syntax):
            guard let rule = computedValueRule(parameter) else {
                throw failure(.unsupportedMember, at: at, item: "computed value \(text(of: syntax))")
            }
            return try valueExpressionNode(syntax, type: rule.type, root: rule.root)
        case .valueMember(nil, let name) where kind == .styleValue:
            guard let index = valueIndex(parameter, base: nil, name: unbackticked(name)) else {
                throw failure(.unsupportedMember, at: at, item: "style \(name)")
            }
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        case .valueMember, .valueChoice:
            return try valueIndexExpression(try commonStyle(argument.value, parameter: parameter, at: at), parameter: parameter, at: at)
        case .closure where kind == .action:
            return try expression(argument.syntax, expected: .function(parameters: [], result: .void))
        case .interpolatedLiteral where kind == .localizedKey:
            return try interpolatedKey(argument.syntax, at: at)
        case .interpolatedLiteral where kind == .localizedResource:
            let key = try interpolatedKey(argument.syntax, at: at)
            try requireResourceParts(key, at: at)
            return key
        case .closure(let closure):
            let wasBuildingChart = isBuildingChart
            isBuildingChart = kind == .chartBuilder
            defer { isBuildingChart = wasBuildingChart }
            return childrenList(try viewBuilderChildren(closure.statements), at: at)
        case .plottable(let label, let value):
            return try plottableArgument(label: label, value: value, at: at)
        case .closedRange(let syntax):
            return try closedRangeNode(syntax, of: kind == .intRange ? .int : .double)
        case .resolved(let value) where solver.isLiteralVariable(value.type) && (kind == .double || kind == .cgFloat || kind == .int):
            return try coerceResolved(value, to: scalarType(kind), at: at)
        case .resolved(let value):
            return value
        default:
            let type = scalarType(kind)
            let value = try coerce(try expression(argument.syntax, expected: type), to: type, syntax: argument.syntax)
            if !isProbingValues, type == .double || type == .int, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: at, item: "view number \(text(of: argument.syntax)) is beyond the limit of 1e9")
            }
            return value
        }
    }

    private func valueIndexExpression(_ value: ViewCallValue, parameter: ViewAPIParameter, at: Int32) throws -> Expr {
        switch value {
        case .valueMember(let base, let name):
            guard let index = valueIndex(parameter, base: base, name: name) else {
                throw failure(.unsupportedMember, at: at, item: "value \(name)")
            }
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        case .valueChoice(let condition, let first, let second):
            let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: condition.position(using: self))
            let then = try valueIndexExpression(first, parameter: parameter, at: at)
            let otherwise = try valueIndexExpression(second, parameter: parameter, at: at)
            return Expr(.ternary(test, then, otherwise), type: .int, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "value argument")
        }
    }

    private func commonStyle(_ value: ViewCallValue, parameter: ViewAPIParameter, at: Int32) throws -> ViewCallValue {
        guard case .valueChoice = value else { return value }
        guard let unified = unifiedStyle(value, valueType: parameter.valueType) else {
            throw failure(.typeMismatch, at: at, item: "style branches of different types", alternative: "use styles of one type in every branch")
        }
        return unified
    }

    private func unifiedStyle(_ value: ViewCallValue, valueType: String?) -> ViewCallValue? {
        guard valueType == shapeStyleType || valueType == colorStyleType else { return value }
        var leaves: [(base: String?, name: String)] = []
        collectStyleLeaves(value, into: &leaves)
        guard leaves.allSatisfy({ $0.base == nil || $0.base == "Color" }) else { return nil }
        let hasQualifiedColor = leaves.contains { $0.base == "Color" }
        if valueType == colorStyleType {
            guard hasQualifiedColor else { return value }
            return leaves.allSatisfy({ isColorMember($0.name) }) ? asColors(value) : nil
        }
        let implicitTypes = leaves.map { $0.base == "Color" ? "Color" : swiftUIShapeStyleTypes[$0.name] }
        if let first = implicitTypes.first, let type = first, implicitTypes.allSatisfy({ $0 == type }) { return value }
        let common = hasQualifiedColor ? "Color" : implicitTypes.compactMap { $0 }.first
        guard common == "Color", leaves.allSatisfy({ isColorMember($0.name) }) else { return nil }
        return asColors(value)
    }

    private func isColorMember(_ name: String) -> Bool {
        swiftUIColorMembers.contains(name)
    }

    private func collectStyleLeaves(_ value: ViewCallValue, into leaves: inout [(base: String?, name: String)]) {
        switch value {
        case .valueMember(let base, let name):
            leaves.append((base, name))
        case .valueChoice(_, let first, let second):
            collectStyleLeaves(first, into: &leaves)
            collectStyleLeaves(second, into: &leaves)
        default:
            break
        }
    }

    private func scoreChoice(_ parameter: ViewAPIParameter, _ value: ViewCallValue) -> Int? {
        switch value {
        case .valueChoice(_, let first, let second):
            guard let left = scoreChoice(parameter, first), let right = scoreChoice(parameter, second) else { return nil }
            return min(left, right)
        default:
            return score(parameter, value)
        }
    }

    private func asColors(_ value: ViewCallValue) -> ViewCallValue {
        switch value {
        case .valueMember(_, let name):
            return .valueMember(base: "Color", name: name)
        case .valueChoice(let condition, let first, let second):
            return .valueChoice(condition: condition, asColors(first), asColors(second))
        default:
            return value
        }
    }

    private func literalNumber(_ value: Expr) -> Double? {
        switch value.kind {
        case .integerLiteral(_, let number), .floatLiteral(let number): number
        case .negate(let operand): literalNumber(operand).map { -$0 }
        default: nil
        }
    }

    private func isStringLiteral(_ syntax: ExprSyntax) -> Bool {
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let element = tuple.elements.first {
            return isStringLiteral(element.expression)
        }
        return syntax.is(StringLiteralExprSyntax.self)
    }

    func localizedStringValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        guard importsSwiftUI, let expected, case .swiftUIValue(let name) = solver.shallow(expected), localizedValueTypes.contains(name),
              let literal = syntax.as(StringLiteralExprSyntax.self) else {
            return nil
        }
        let at = position(of: syntax)
        let type = TypeRef.swiftUIValue(name)
        guard literal.segments.contains(where: { $0.is(ExpressionSegmentSyntax.self) }) else {
            let plain = try expression(syntax, expected: .string)
            return Expr(.view(api: interpolationAPI, arguments: [plain]), type: type, position: at)
        }
        let key = try interpolatedKey(syntax, at: at)
        if type == localizedResourceType {
            try requireResourceParts(key, at: at)
        }
        return Expr(key.kind, type: type, position: at)
    }

    private func requireResourceParts(_ key: Expr, at: Int32) throws {
        guard case .view(_, let parts) = key.kind else { return }
        for part in parts.compactMap({ $0 }) {
            switch part.kind {
            case .stringLiteral: continue
            case .view(let api, _) where api == stringPartAPI: continue
            default: break
            }
            let type = solver.shallow(part.type)
            if type == .int || type == .double { continue }
            throw failure(.unsupportedSyntax, at: at, item: "this interpolation in a LocalizedStringResource", alternative: "interpolate Int, Double or String values")
        }
    }

    private func interpolatedKey(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        if let literal = syntax.as(StringLiteralExprSyntax.self) {
            for segment in literal.segments {
                if let part = segment.as(ExpressionSegmentSyntax.self)?.expressions.first?.expression, isStringLiteral(part) {
                    throw failure(.unsupportedSyntax, at: at, item: "string literal inside an interpolation")
                }
            }
        }
        let start = solver.variableCount
        let outerLiteral = formattedKeyLiteral
        formattedKeyLiteral = syntax.as(StringLiteralExprSyntax.self)?.id
        defer { formattedKeyLiteral = outerLiteral }
        let value = try expression(syntax, expected: .string)
        solver.applyLiteralDefaults(from: start)
        guard case .interpolation(let parts) = value.kind else {
            throw failure(.unsupportedSyntax, at: at, item: "interpolation in a view argument")
        }
        let arguments = try parts.map { part -> Expr? in
            switch part.kind {
            case .stringLiteral:
                return part
            case .view(let api, _) where api == formattedTextPartAPI:
                return part
            default:
                break
            }
            switch solver.shallow(part.type) {
            case .int, .double:
                return part
            case .string:
                return Expr(.view(api: stringPartAPI, arguments: [part]), type: .view, position: at)
            case .swiftUIValue(let name) where name == textValueType:
                return Expr(.view(api: textPartAPI, arguments: [part]), type: .view, position: at)
            case .swiftUIValue:
                throw failure(.unsupportedSyntax, at: at, item: "interpolation of \(solver.describe(part.type)) in a view")
            case .view, .function, .void, .stateBox, .variable:
                throw failure(.unsupportedSyntax, at: at, item: "interpolation of \(solver.describe(part.type)) in a view", alternative: "use String(value)")
            case .bool, .array, .optional, .structure, .enumeration:
                let described = Expr(.interpolation([part]), type: .string, position: part.position)
                return Expr(.view(api: stringPartAPI, arguments: [described]), type: .view, position: at)
            }
        }
        return Expr(.view(api: interpolationAPI, arguments: arguments), type: .view, position: at)
    }

    private func unbackticked(_ name: String) -> String {
        name.count > 2 && name.hasPrefix("`") && name.hasSuffix("`") ? String(name.dropFirst().dropLast()) : name
    }

    private func scalarType(_ kind: ViewParameterKind) -> TypeRef {
        switch kind {
        case .double, .cgFloat: .double
        case .int: .int
        case .bool: .bool
        default: .string
        }
    }
}

private let maximumViewDepth = 128
private let interpolationAPI = -1
private let stringPartAPI = -2
private let conditionalAPI = -3
private let plottableAPI = -6
private let closedRangeAPI = -10
private let unboundedNumberAPI = -8
private let colorViewAPI = -9
private let staticValueAPI = -11
let firstClassValueTypes: Set<String> = ["Angle", "Color", "Font"]
let localizedValueTypes: Set<String> = ["LocalizedStringKey", "LocalizedStringResource"]
let textValueType = "Text"
private let textPartAPI = -12
private var localizedKeyType: TypeRef { .swiftUIValue("LocalizedStringKey") }
private var localizedResourceType: TypeRef { .swiftUIValue("LocalizedStringResource") }

enum ValueRoot {
    case implicit(String)
    case named(String)
}

private func isOptionalCaseName(_ name: String) -> Bool {
    name == "none" || name == "some"
}
private let computedValueTypes = Set(swiftUIEntries.compactMap(\.valueType))
private let staticShapeNames = Set(swiftUIEntries.filter(\.isStaticMember).map(\.name))

struct ValueProbeKey: Hashable {
    let id: SyntaxIdentifier
    let type: String
    let root: ComputedRoot
}

enum ComputedRoot: Hashable {
    case any
    case colorStyle
    case qualified

    func allowsImplicit(_ name: String) -> Bool {
        switch self {
        case .any: true
        case .colorStyle: swiftUIShapeStyleTypes[name] == "Color"
        case .qualified: false
        }
    }
}
private let unboundedParameterLabels: Set<String> = ["maxWidth", "maxHeight"]
private let maximumConditions = 64
private let childViewTypePrefix = "struct:"
private let shapeStyleColorType = "ShapeStyleColor"
private let shapeStyleType = "AnyShapeStyleValue"
private let colorStyleType = "ColorStyleValue"

private let swiftUIColorMembers: Set<String> = Set(
    (swiftUIValues[shapeStyleType] ?? []).filter { $0.hasPrefix("Color.") }.map { String($0.dropFirst("Color.".count)) }
)

private func isShapeStyle(_ valueType: String?) -> Bool {
    valueType == shapeStyleColorType || valueType == shapeStyleType || valueType == colorStyleType
}
private let maximumViewNumber = 1e9

enum ViewCallValue {
    case stringLiteral
    case interpolatedLiteral
    case integerLiteral
    case floatLiteral
    case booleanLiteral
    case closure(ClosureExprSyntax)
    case resolved(Expr)
    case valueMember(base: String?, name: String)
    indirect case valueChoice(condition: FoldedExpr, ViewCallValue, ViewCallValue)
    case unboundedNumber
    case valueExpression(ExprSyntax)
    case shapeExpression(ExprSyntax)
    case plottable(label: ExprSyntax, value: ExprSyntax)
    case closedRange(SequenceExprSyntax)
    case unbridged
}

struct ViewCallArgument {
    let label: String?
    let syntax: ExprSyntax
    let value: ViewCallValue
    var isTrailing = false
}
