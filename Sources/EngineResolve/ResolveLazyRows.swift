import EngineBytecode
import EngineIR
import SwiftSyntax

private let lazyContainerNames: Set<String> = ["LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid"]
private let lazyContentGroupNames: Set<String> = ["Group", "Section"]
private let lazyListRowObstacleNames: Set<String> = [
    "View.listRowBackground", "View.listRowInsets", "View.listRowSeparator", "View.listRowSeparatorTint", "View.listItemTint",
    "View.listSectionSeparator", "View.listSectionSeparatorTint", "DisclosureGroup.init",
]
private let lazyListRowObstacleAPIs: Set<Int> = Set(swiftUIEntries.filter { lazyListRowObstacleNames.contains("\($0.owner).\($0.name)") }.map(\.id))
private let lazyEditedRowObstacleAPIs: Set<Int> = Set(swiftUIEntries.filter { $0.owner == "View" && ["deleteDisabled", "moveDisabled"].contains($0.name) }.map(\.id))
private let lazyListRowIOSObstacleAPIs: Set<Int> = Set(swiftUIEntries.filter { $0.owner == "View" && $0.name == "swipeActions" }.map(\.id))

private let lazyRowSpecialAPIs: Set<Int> = [
    -1, -2, -3, -4, -5, -6, -7, -8, -9, -10, -11, -12, -13, -14, -15, -17, -18,
    navigationLinkAPI, -38, -39, -40, -41, -42, -44, -45, -46, -47, -48, -50, -51, -57, -65, -73, -74, -75, -76, lazyRowsViewAPI,
]

private let negativeModifierAPIs: Set<Int> = [-15, -17, -38, -42, -50]
private let swiftUIAPIsByID = Dictionary(swiftUIEntries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

private let lazyRowMultipleViewAPIs: Set<Int> = {
    let names = ["Group.init", "Section.init", "EmptyView.init", "ForEach.init", "TupleView.init"]
    return Set(names.flatMap { swiftUIAPIsByName[$0]?.map(\.id) ?? [] }).union([-1, -2, -3, -4, -5, -12, lazyRowsViewAPI])
}()

struct LazyRowCandidate {
    let expression: Expr
    let owner: FunctionDecl
    var eagerRows: [Expr] = []
    var isListRow = false
}

enum LazyRowCandidateResult {
    case eager
    case lazy
    case lazyCapturingNavigation
}

enum LazyRowContainer {
    case stack
    case list
}

extension Resolver {
    func lazyRowSite(of call: FunctionCallExprSyntax, name: String, ignoring ignored: String?) -> LazyRowContainer? {
        guard ignored == nil else { return nil }
        switch name {
        case "ForEach":
            let edited = editingChainTop(above: call)
            guard let container = lazyContainer(holding: edited ?? Syntax(call)), container == .stack || !isInsideLinkSelectionList,
                  edited == nil || (container == .list && platform == .macOS) else { return nil }
            return container
        case "List":
            guard nominalType(named: "List") == nil, !isInsideLinkSelectionList else { return nil }
            return .list
        default:
            return nil
        }
    }

    private func editingChainTop(above call: FunctionCallExprSyntax) -> Syntax? {
        var top: Syntax?
        var current = Syntax(call)
        while let member = current.parent?.as(MemberAccessExprSyntax.self), member.base?.id == current.id,
              let modifier = member.parent?.as(FunctionCallExprSyntax.self), modifier.calledExpression.id == member.id,
              isListEditingModifier(member.declName.baseName.text) {
            top = Syntax(modifier)
            current = Syntax(modifier)
        }
        return top
    }

    func noteLazyRowCandidate(_ expression: Expr, container: LazyRowContainer, eagerRows: [Expr]) {
        lazyRowCandidates.append(LazyRowCandidate(expression: expression, owner: currentFunction, eagerRows: eagerRows, isListRow: container == .list))
    }

    private func lazyContainer(holding node: Syntax) -> LazyRowContainer? {
        guard let item = node.parent, item.is(CodeBlockItemSyntax.self),
              let list = item.parent, list.is(CodeBlockItemListSyntax.self),
              let closure = list.parent?.as(ClosureExprSyntax.self),
              let call = contentCall(of: closure),
              let name = call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text,
              nominalType(named: name) == nil else {
            return nil
        }
        if lazyContainerNames.contains(name) { return .stack }
        if isLazyListContainer(name, call) { return .list }
        guard lazyContentGroupNames.contains(name) else { return nil }
        return lazyContainer(holding: Syntax(call))
    }

    private func isLazyListContainer(_ name: String, _ call: FunctionCallExprSyntax) -> Bool {
        guard name == "List" || (name == "Form" && platform == .iOS) else { return false }
        return call.arguments.allSatisfy { $0.label?.text == "content" } && call.additionalTrailingClosures.isEmpty
    }

    private func contentCall(of closure: ClosureExprSyntax) -> FunctionCallExprSyntax? {
        if let call = closure.parent?.as(FunctionCallExprSyntax.self), call.trailingClosure?.id == closure.id {
            return call
        }
        guard let argument = closure.parent?.as(LabeledExprSyntax.self), argument.label?.text == "content",
              let call = argument.parent?.parent?.as(FunctionCallExprSyntax.self) else {
            return nil
        }
        return call
    }

    func makeLazyRows() -> FunctionDecl? {
        var made = false
        var capturesNavigation = false
        for candidate in lazyRowCandidates {
            switch makeLazyRow(candidate) {
            case .eager:
                keepEagerRows(of: candidate)
            case .lazy: made = true
            case .lazyCapturingNavigation:
                made = true
                capturesNavigation = true
            }
        }
        guard made else { return nil }
        if capturesNavigation {
            lazyRowRestoredGlobals = navigationStateLazyRowsCapture
        }
        let function = FunctionDecl(name: "invokeLazyRow", position: 0)
        let closureType = TypeRef.function(parameters: [.int], result: .view)
        let closure = Variable(name: "row", isMutable: false, type: closureType, owner: function)
        let index = Variable(name: "index", isMutable: false, type: .int, owner: function)
        function.parameters = [Parameter(label: nil, variable: closure, defaultValue: nil), Parameter(label: nil, variable: index, defaultValue: nil)]
        function.result = .view
        let call = Expr(.closureCall(Expr(.variable(closure), type: closureType, position: 0), [Expr(.variable(index), type: .int, position: 0)]), type: .view, position: 0)
        function.body = [.returnValue(call, position: 0)]
        allFunctions.append(function)
        return function
    }

    private func keepEagerRows(of candidate: LazyRowCandidate) {
        guard case .forEachViews(let element, let source, let id, let idKind, _) = candidate.expression.kind else { return }
        candidate.expression.kind = .forEachViews(element: element, source: source, id: id, idKind: idKind, body: candidate.eagerRows)
    }

    func rejectRowsReadingAVarChangedLater() {
        for site in forEachRowSites {
            guard case .forEachViews(let element, _, let id, _, let body) = site.expression.kind else { continue }
            var declared: Set<ObjectIdentifier> = [ObjectIdentifier(element)]
            var free: [Variable] = []
            for value in [id] + body {
                collectDeclarations(in: value, into: &declared)
            }
            for value in [id] + body {
                collectFreeVariables(in: value, declared: declared, into: &free)
            }
            let start = site.expression.position
            var functions: [FunctionDecl]?
            for variable in free where variable.isMutable && !variable.isGlobal && !variable.isFileScope {
                let isWrite: (Expr) -> Bool = { $0.rootVariable === variable }
                let isLaterWrite: (Expr) -> Bool = { $0.position > start && $0.rootVariable === variable }
                let nested = functions ?? nestedFunctions(in: site.owner.body)
                functions = nested
                let isWritten = writes(site.owner.body, where: isLaterWrite)
                    || nested.contains { writes($0.body, where: isLaterWrite) }
                    || deferredStatementBodies.contains { writes($0, where: isWrite) }
                guard isWritten else { continue }
                report(
                    .unsupportedSyntax, at: start, item: "ForEach rows reading var \(variable.name), which the body changes after the ForEach or in a defer",
                    alternative: "finish changing \(variable.name) before the ForEach and outside defer, or read a let copied from it after the last change"
                )
                break
            }
        }
    }

    private func writes(_ statements: [Stmt], where isTarget: (Expr) -> Bool) -> Bool {
        statements.contains { statement in
            statement.assigns(where: isTarget) || statement.expressions.contains { $0.mutates(where: isTarget) }
        }
    }

    private func nestedFunctions(in statements: [Stmt]) -> [FunctionDecl] {
        var found: [FunctionDecl] = []
        var seen: Set<ObjectIdentifier> = []
        collectFunctions(in: statements, into: &found, seen: &seen)
        return found
    }

    private func collectFunctions(in statements: [Stmt], into found: inout [FunctionDecl], seen: inout Set<ObjectIdentifier>) {
        collectLocalFunctions(in: statements, into: &found, seen: &seen)
        for statement in statements {
            for expression in statement.expressions {
                collectClosures(in: expression, into: &found, seen: &seen)
            }
        }
    }

    private func collectLocalFunctions(in statements: [Stmt], into found: inout [FunctionDecl], seen: inout Set<ObjectIdentifier>) {
        for statement in statements {
            if case .localFunction(_, let function) = statement {
                addNestedFunction(function, into: &found, seen: &seen)
            }
            for body in statementBodies(of: statement) {
                collectLocalFunctions(in: body, into: &found, seen: &seen)
            }
        }
    }

    private func collectClosures(in expression: Expr, into found: inout [FunctionDecl], seen: inout Set<ObjectIdentifier>) {
        switch expression.kind {
        case .closure(let function):
            addNestedFunction(function, into: &found, seen: &seen)
        case .viewStatements(let body, _):
            collectLocalFunctions(in: body, into: &found, seen: &seen)
        default:
            break
        }
        for child in expression.children {
            collectClosures(in: child, into: &found, seen: &seen)
        }
    }

    private func addNestedFunction(_ function: FunctionDecl, into found: inout [FunctionDecl], seen: inout Set<ObjectIdentifier>) {
        guard seen.insert(ObjectIdentifier(function)).inserted else { return }
        found.append(function)
        collectFunctions(in: function.body, into: &found, seen: &seen)
    }

    private func makeLazyRow(_ candidate: LazyRowCandidate) -> LazyRowCandidateResult {
        let expression = candidate.expression
        guard case .forEachViews(let element, let source, let id, let idKind, let body) = expression.kind else { return .eager }
        var reached: Set<ObjectIdentifier> = []
        guard body.count == 1, isSingleView(body[0], reached: &reached) else { return .eager }
        let isEdited = editedRowExpressions.contains(ObjectIdentifier(expression))
        let watched = navigationStateLazyRowsCapture
        var navigationReads: [Variable] = []
        var walked: Set<ObjectIdentifier> = []
        let blocked = ([id] + body).contains { value in
            rowReaches(value, visited: &walked) { expression in
                for global in watched where expression.reads(global) && !navigationReads.contains(where: { $0 === global }) {
                    navigationReads.append(global)
                }
                return candidate.isListRow && isListRowObstacle(expression, isEdited: isEdited)
            }
        }
        if blocked { return .eager }
        var visited: Set<ObjectIdentifier> = []
        var declared: Set<ObjectIdentifier> = [ObjectIdentifier(element)]
        for value in [id] + body {
            collectDeclarations(in: value, into: &declared)
        }
        for value in [id] + body where lazyRowObstacle(in: value, locals: declared, visited: &visited) {
            return .eager
        }
        var free: [Variable] = []
        for value in [id] + body {
            collectFreeVariables(in: value, declared: declared, into: &free)
        }
        guard free.allSatisfy({ !$0.isMutable }), free.allSatisfy({ $0.localFunction == nil }) else { return .eager }
        let heldType: TypeRef
        switch source {
        case .array(let array): heldType = array.type
        case .range: heldType = .int
        }
        let held = Variable(name: "$lazyRows", isMutable: false, type: heldType, owner: candidate.owner)
        let builder = FunctionDecl(name: "lazyRow", position: expression.position)
        let index = Variable(name: "$lazyIndex", isMutable: false, type: .int, owner: builder)
        builder.parameters = [Parameter(label: nil, variable: index, defaultValue: nil)]
        builder.result = .view
        builder.parent = candidate.owner
        nextViewSite += 1
        let rows = LazyRows(
            element: element, source: source, id: id, idKind: idKind, body: body, site: nextViewSite, held: held, builder: builder, index: index,
            isListRow: candidate.isListRow
        )
        rows.comparedCaptures = closureCaptures(of: body, declared: declared)
        markDeclaredEquality(reachableFrom: rows.comparedCaptures)
        let row = Expr(.lazyRow(rows), type: .view, position: expression.position)
        held.isCaptured = true
        for variable in free {
            variable.isCaptured = true
        }
        allFunctions.append(builder)
        guard !navigationReads.isEmpty else {
            builder.body = [.returnValue(row, position: expression.position)]
            builder.captures = [held] + free
            expression.kind = .lazyForEachViews(rows)
            return .lazy
        }
        let capture = capturingNavigationState(navigationReads, owner: candidate.owner, builder: builder, row: row)
        builder.body = capture.builderBody
        builder.captures = [held] + free + capture.snapshots
        let result = Variable(name: "$lazyRows", isMutable: true, type: .view, owner: candidate.owner)
        let lazy = Expr(.lazyForEachViews(rows), type: .view, position: expression.position)
        expression.kind = .viewStatements(capture.declarations + [.assign(target: Expr(.variable(result), type: .view, position: expression.position), value: lazy, position: expression.position)], result: result)
        return .lazyCapturingNavigation
    }

    private func closureCaptures(of body: [Expr], declared: Set<ObjectIdentifier>) -> [Variable] {
        var captured: [Variable] = []
        for value in body {
            collectFreeVariables(in: value, declared: declared, into: &captured)
        }
        return captured
    }

    private func markDeclaredEquality(reachableFrom captures: [Variable]) {
        var visited: Set<ObjectIdentifier> = []
        for variable in captures {
            markDeclaredEquality(of: variable.type, visited: &visited)
        }
    }

    private func markDeclaredEqualityOfEveryClosureCapture(visited: inout Set<ObjectIdentifier>) {
        guard !closureCaptureEqualityMarked else { return }
        closureCaptureEqualityMarked = true
        for function in allFunctions {
            for variable in function.captures {
                markDeclaredEquality(of: variable.type, visited: &visited)
            }
        }
    }

    private func markDeclaredEquality(of type: TypeRef, visited: inout Set<ObjectIdentifier>) {
        switch solver.shallow(type) {
        case .optional(let wrapped), .array(let wrapped), .stateBox(let wrapped), .sequence(_, let wrapped):
            markDeclaredEquality(of: wrapped, visited: &visited)
        case .function:
            markDeclaredEqualityOfEveryClosureCapture(visited: &visited)
        case .structure(let structure):
            guard visited.insert(ObjectIdentifier(structure)).inserted else { return }
            structure.declaredEquality = declaredEquality(of: .structure(structure))
            for field in structure.fields {
                markDeclaredEquality(of: field.type, visited: &visited)
            }
        case .enumeration(let enumeration):
            guard visited.insert(ObjectIdentifier(enumeration)).inserted else { return }
            enumeration.declaredEquality = declaredEquality(of: .enumeration(enumeration))
            for field in enumeration.cases.flatMap(\.payload) {
                markDeclaredEquality(of: field.type, visited: &visited)
            }
        default:
            break
        }
    }

    private func declaredEquality(of type: TypeRef) -> DeclaredEquality {
        guard let identifier = nominalIdentity(type), equatableDeclarations[identifier] != nil else { return .none }
        return customOperator("==", on: type) == nil ? .synthesized : .custom
    }

    private func isListRowObstacle(_ expression: Expr, isEdited: Bool) -> Bool {
        guard case .view(let api, _) = expression.kind else { return false }
        if lazyListRowObstacleAPIs.contains(api) { return true }
        if isEdited, lazyEditedRowObstacleAPIs.contains(api) { return true }
        if platform == .iOS, lazyListRowIOSObstacleAPIs.contains(api) { return true }
        return platform == .macOS && api == changeObserverAPI
    }

    private func rowReaches(_ expression: Expr, visited: inout Set<ObjectIdentifier>, where matches: (Expr) -> Bool) -> Bool {
        if matches(expression) { return true }
        switch expression.kind {
        case .call(let function, _), .localCall(_, let function, _), .mutatingCall(let function, _, _), .functionReference(let function), .closure(let function):
            if visited.insert(ObjectIdentifier(function)).inserted, function.body.contains(where: { rowReaches($0, visited: &visited, where: matches) }) {
                return true
            }
        case .viewStatements(let statements, _):
            if statements.contains(where: { rowReaches($0, visited: &visited, where: matches) }) { return true }
        case .defaultArgument(let value):
            if rowReaches(value, visited: &visited, where: matches) { return true }
        case .fieldDefault(let field):
            if let value = field.defaultValue, rowReaches(value, visited: &visited, where: matches) { return true }
        default:
            break
        }
        return expression.children.contains { rowReaches($0, visited: &visited, where: matches) }
    }

    private func rowReaches(_ statement: Stmt, visited: inout Set<ObjectIdentifier>, where matches: (Expr) -> Bool) -> Bool {
        if statement.expressions.contains(where: { rowReaches($0, visited: &visited, where: matches) }) { return true }
        return statementBodies(of: statement).contains { body in body.contains { rowReaches($0, visited: &visited, where: matches) } }
    }

    private func isSingleView(_ expression: Expr, reached: inout Set<ObjectIdentifier>) -> Bool {
        switch expression.kind {
        case .view(let api, let arguments):
            guard api >= 0 || lazyRowSpecialAPIs.contains(api), !multipleViewAPIs.contains(api) else { return false }
            let isModifier = api >= 0 ? swiftUIAPIsByID[api]?.hasReceiver == true : negativeModifierAPIs.contains(api)
            guard isModifier else { return true }
            guard let receiver = arguments.first ?? nil else { return false }
            return isSingleView(receiver, reached: &reached)
        case .viewScope(_, let inner), .keyedViewScope(_, let inner):
            return isSingleView(inner, reached: &reached)
        case .call(let function, _):
            guard reached.insert(ObjectIdentifier(function)).inserted, function.body.count == 1,
                  case .returnValue(let root?, _) = function.body[0] else { return false }
            return isSingleView(root, reached: &reached)
        case .viewStatements:
            return isNavigationLink(expression)
        default:
            return false
        }
    }

    private func isNavigationLink(_ expression: Expr) -> Bool {
        switch expression.kind {
        case .view(let api, _):
            return api == navigationLinkAPI
        case .viewScope(_, let inner):
            return isNavigationLink(inner)
        case .viewStatements(let statements, let result):
            let assigned = statements.compactMap { statement -> Expr? in
                guard case .assign(let target, let value, _) = statement, case .variable(let variable) = target.kind, variable === result else { return nil }
                return value
            }
            guard assigned.count == 1, let value = assigned.first else { return false }
            return isNavigationLink(value)
        default:
            return false
        }
    }

    private var multipleViewAPIs: Set<Int> {
        lazyRowMultipleViewAPIs
    }

    private func collectDeclarations(in expression: Expr, into declared: inout Set<ObjectIdentifier>) {
        switch expression.kind {
        case .viewStatements(let statements, let result):
            declared.insert(ObjectIdentifier(result))
            for statement in statements {
                collectDeclarations(in: statement, into: &declared)
            }
        case .optionalChain(_, let binding, _):
            declared.insert(ObjectIdentifier(binding))
        case .forEachViews(let element, _, _, _, _):
            declared.insert(ObjectIdentifier(element))
        case .lazyForEachViews(let rows):
            declared.insert(ObjectIdentifier(rows.held))
            declared.insert(ObjectIdentifier(rows.element))
            for value in rows.source.expressions + [rows.id] {
                collectDeclarations(in: value, into: &declared)
            }
            return
        case .optionalTry(let value, let recover):
            collectDeclarations(in: value, into: &declared)
            collectDeclarations(in: recover, into: &declared)
            return
        default:
            break
        }
        for child in expression.children {
            collectDeclarations(in: child, into: &declared)
        }
    }

    private func collectDeclarations(in statement: Stmt, into declared: inout Set<ObjectIdentifier>) {
        switch statement {
        case .declare(let variable, _), .localFunction(let variable, _):
            declared.insert(ObjectIdentifier(variable))
        case .forRange(let variable, _, _, _, let body, _, _), .forArray(let variable, _, let body, _):
            declared.insert(ObjectIdentifier(variable))
            for inner in body { collectDeclarations(in: inner, into: &declared) }
        case .optionalChained(_, let binding, let body):
            declared.insert(ObjectIdentifier(binding))
            for inner in body { collectDeclarations(in: inner, into: &declared) }
        case .ifElse(let conditions, let then, let otherwise):
            declareBound(conditions, into: &declared)
            for inner in then + otherwise { collectDeclarations(in: inner, into: &declared) }
        case .guardElse(let conditions, let otherwise):
            declareBound(conditions, into: &declared)
            for inner in otherwise { collectDeclarations(in: inner, into: &declared) }
        case .whileLoop(let conditions, let body, _):
            declareBound(conditions, into: &declared)
            for inner in body { collectDeclarations(in: inner, into: &declared) }
        case .repeatWhile(let body, _, _), .block(let body):
            for inner in body { collectDeclarations(in: inner, into: &declared) }
        case .switchOver(_, let cases, _):
            for switchCase in cases {
                for pattern in switchCase.patterns {
                    for variable in pattern.boundVariables { declared.insert(ObjectIdentifier(variable)) }
                }
                for inner in switchCase.body { collectDeclarations(in: inner, into: &declared) }
            }
        case .doCatch(let body, let dispatch):
            for inner in body + dispatch { collectDeclarations(in: inner, into: &declared) }
        case .throwError(let inner):
            collectDeclarations(in: inner, into: &declared)
        default:
            break
        }
        for value in statement.expressions {
            collectDeclarations(in: value, into: &declared)
        }
    }

    private func declareBound(_ conditions: [Condition], into declared: inout Set<ObjectIdentifier>) {
        for condition in conditions {
            for variable in condition.boundVariables { declared.insert(ObjectIdentifier(variable)) }
        }
    }

    private func collectFreeVariables(in expression: Expr, declared: Set<ObjectIdentifier>, into free: inout [Variable]) {
        func add(_ variable: Variable) {
            guard !variable.isGlobal, !variable.isFileScope, !declared.contains(ObjectIdentifier(variable)),
                  !free.contains(where: { $0 === variable }) else { return }
            free.append(variable)
        }
        switch expression.kind {
        case .variable(let variable):
            add(variable)
        case .localCall(let variable, let function, _):
            add(variable)
            function.captures.forEach(add)
        case .closure(let function), .functionReference(let function):
            function.captures.filter { $0 !== function.selfReference }.forEach(add)
        case .lazyForEachViews(let rows):
            rows.builder.captures.filter { $0 !== rows.held }.forEach(add)
            for value in rows.source.expressions + [rows.id] {
                collectFreeVariables(in: value, declared: declared, into: &free)
            }
            return
        case .viewStatements(let statements, _):
            for statement in statements {
                collectFreeVariables(in: statement, declared: declared, into: &free)
            }
            return
        case .optionalTry(let value, let recover):
            collectFreeVariables(in: value, declared: declared, into: &free)
            collectFreeVariables(in: recover, declared: declared, into: &free)
            return
        default:
            break
        }
        for child in expression.children {
            collectFreeVariables(in: child, declared: declared, into: &free)
        }
    }

    private func collectFreeVariables(in statement: Stmt, declared: Set<ObjectIdentifier>, into free: inout [Variable]) {
        switch statement {
        case .forRange(_, _, _, _, let body, _, _), .forArray(_, _, let body, _), .optionalChained(_, _, let body),
             .whileLoop(_, let body, _), .repeatWhile(let body, _, _), .block(let body):
            for inner in body { collectFreeVariables(in: inner, declared: declared, into: &free) }
        case .ifElse(let conditions, let then, let otherwise):
            for value in conditions.flatMap(\.expressions) { collectFreeVariables(in: value, declared: declared, into: &free) }
            for inner in then + otherwise { collectFreeVariables(in: inner, declared: declared, into: &free) }
        case .guardElse(let conditions, let otherwise):
            for value in conditions.flatMap(\.expressions) { collectFreeVariables(in: value, declared: declared, into: &free) }
            for inner in otherwise { collectFreeVariables(in: inner, declared: declared, into: &free) }
        case .switchOver(_, let cases, _):
            for switchCase in cases {
                for value in switchCase.patterns.flatMap(\.expressions) + (switchCase.guardCondition.map { [$0] } ?? []) {
                    collectFreeVariables(in: value, declared: declared, into: &free)
                }
                for inner in switchCase.body { collectFreeVariables(in: inner, declared: declared, into: &free) }
            }
        case .doCatch(let body, let dispatch):
            for inner in body + dispatch { collectFreeVariables(in: inner, declared: declared, into: &free) }
        case .throwError(let inner):
            collectFreeVariables(in: inner, declared: declared, into: &free)
        case .localFunction(_, let function):
            function.captures.forEach { variable in
                guard !variable.isGlobal, !variable.isFileScope, !declared.contains(ObjectIdentifier(variable)),
                      !free.contains(where: { $0 === variable }) else { return }
                free.append(variable)
            }
        default:
            break
        }
        for value in statement.expressions {
            collectFreeVariables(in: value, declared: declared, into: &free)
        }
    }

    private func lazyRowObstacle(in expression: Expr, locals: Set<ObjectIdentifier>, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch expression.kind {
        case .variable(let variable) where isJSONTape(variable):
            return true
        case .variable(let variable) where (variable.isGlobal || variable.isFileScope) && variable.isMutable && !lazyStaticCells.contains(ObjectIdentifier(variable))
            && !isNavigationStateLazyRowsCapture(variable):
            return true
        case .builtin(.print, _), .builtin(.uuidRandom, _), .builtin(.taskSleep, _), .closureCall:
            return true
        case .builtin(.library(let function), let arguments):
            if function.hasSideEffect { return true }
            if function.mutatesFirstArgument, let target = arguments.first, !isLocalTarget(target, locals) { return true }
        case .builtin(.arrayAppend, let arguments), .builtin(.arrayRemoveLast, let arguments), .builtin(.boolToggle, let arguments),
             .builtin(.arrayInsert, let arguments), .builtin(.arrayRemoveAt, let arguments), .builtin(.arrayRemoveAll, let arguments):
            if let target = arguments.first, !isLocalTarget(target, locals) { return true }
        case .builtin(.trapIfNavigationWouldReorder, _), .builtin(.trapIfNavigationTooDeep, _), .builtin(.trapIfNavigationDidNotSettle, _):
            return true
        case .mutatingCall(let function, let target, _):
            if !isLocalTarget(target, locals) || functionHasLazyRowObstacle(function, visited: &visited) { return true }
        case .call(let function, _), .localCall(_, let function, _), .functionReference(let function), .closure(let function):
            if functionHasLazyRowObstacle(function, visited: &visited) { return true }
        case .view(let api, let arguments):
            guard api >= 0 || lazyRowSpecialAPIs.contains(api) else { return true }
            for argument in arguments.compactMap({ $0 }) {
                if case .closure = argument.kind { continue }
                if lazyRowObstacle(in: argument, locals: locals, visited: &visited) { return true }
            }
            return false
        case .viewStatements(let statements, _):
            return statements.contains { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }
        case .lazyForEachViews(let rows):
            return (rows.source.expressions + [rows.id]).contains { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }
        case .defaultArgument(let value):
            if lazyRowObstacle(in: value, locals: locals, visited: &visited) { return true }
        case .fieldDefault(let field):
            if let value = field.defaultValue, lazyRowObstacle(in: value, locals: locals, visited: &visited) { return true }
        case .optionalTry(let value, let recover):
            return lazyRowObstacle(in: value, locals: locals, visited: &visited) || lazyRowObstacle(in: recover, locals: locals, visited: &visited)
        default:
            break
        }
        return expression.children.contains { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }
    }

    private func lazyRowObstacle(in statement: Stmt, locals: Set<ObjectIdentifier>, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch statement {
        case .assign(let target, _, _), .compoundAssign(_, let target, _, _), .delegateInitialization(let target, _, _):
            if !isLocalTarget(target, locals) { return true }
        default:
            break
        }
        let nested: [Stmt]
        switch statement {
        case .ifElse(_, let then, let otherwise): nested = then + otherwise
        case .guardElse(_, let otherwise): nested = otherwise
        case .whileLoop(_, let body, _), .repeatWhile(let body, _, _), .forRange(_, _, _, _, let body, _, _), .forArray(_, _, let body, _),
             .block(let body), .optionalChained(_, _, let body):
            nested = body
        case .switchOver(_, let cases, _): nested = cases.flatMap(\.body)
        case .doCatch(let body, let dispatch): nested = body + dispatch
        case .throwError(let inner): nested = [inner]
        case .localFunction: return true
        default: nested = []
        }
        var expressions = statement.expressions
        switch statement {
        case .ifElse(let conditions, _, _), .guardElse(let conditions, _), .whileLoop(let conditions, _, _):
            expressions += conditions.flatMap(\.expressions)
        case .switchOver(_, let cases, _):
            expressions += cases.compactMap(\.guardCondition) + cases.flatMap { $0.patterns.flatMap(\.expressions) }
        default:
            break
        }
        if expressions.contains(where: { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }) { return true }
        return nested.contains { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }
    }

    private func functionHasLazyRowObstacle(_ function: FunctionDecl, visited: inout Set<ObjectIdentifier>) -> Bool {
        guard visited.insert(ObjectIdentifier(function)).inserted else { return false }
        if function.isAsync { return true }
        var locals: Set<ObjectIdentifier> = Set(function.parameters.map { ObjectIdentifier($0.variable) })
        if let selfVariable = function.selfVariable, function.isMutating { locals.insert(ObjectIdentifier(selfVariable)) }
        for statement in function.body {
            collectDeclarations(in: statement, into: &locals)
        }
        return function.body.contains { lazyRowObstacle(in: $0, locals: locals, visited: &visited) }
    }

    private func isLocalTarget(_ target: Expr, _ locals: Set<ObjectIdentifier>) -> Bool {
        switch target.kind {
        case .variable(let variable):
            return locals.contains(ObjectIdentifier(variable)) && !variable.isGlobal && !variable.isFileScope
        case .field(let base, _):
            if case .structure(let structure) = solver.shallow(base.type), structure.isClass { return false }
            return isLocalTarget(base, locals)
        case .subscriptGet(let base, _), .forceUnwrap(let base):
            return isLocalTarget(base, locals)
        default:
            return false
        }
    }
}
