import EngineDiagnostics
import EngineIR
import SwiftSyntax

let splitViewAPI = -35

private let splitAlternative = "write NavigationSplitView { List(items, selection: $selected) { item in ... } } detail: { ... }"
private let columnLinkAlternative = "select rows with List(items, selection: $selected) and NavigationLink(value:) of the selection's type, show the selection in detail:, or put a NavigationStack inside the column"

struct SplitColumnContext {
    var stacks: Int
    var selectionTypes: [TypeRef]
}

extension Resolver {
    func navigationSplitView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if let argument = call.arguments.first {
            throw failure(.unsupportedMember, at: position(of: argument), item: "NavigationSplitView(\(argument.label?.text ?? "_"):)", alternative: splitAlternative)
        }
        guard let sidebar = call.trailingClosure, sidebar.signature == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationSplitView without a sidebar closure", alternative: splitAlternative)
        }
        let labels = call.additionalTrailingClosures.map(\.label.text)
        guard labels == ["detail"] || labels == ["content", "detail"],
              call.additionalTrailingClosures.allSatisfy({ $0.closure.signature == nil }) else {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationSplitView columns \(labels)", alternative: splitAlternative)
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let sidebarViews = try splitColumn(sidebar, at: at)
        var contentViews: Expr?
        if labels.count == 2 {
            contentViews = try call.additionalTrailingClosures.first.map { try splitColumn($0.closure, at: at) }
        }
        guard let detail = call.additionalTrailingClosures.last?.closure else { throw ResolveAbort() }
        let detailViews = try splitColumn(detail, at: at)
        return Expr(.view(api: splitViewAPI, arguments: [sidebarViews, contentViews, detailViews]), type: .view, position: at)
    }

    private func splitColumn(_ closure: ClosureExprSyntax, at: Int32) throws -> Expr {
        let saved = splitColumnContext
        let stacks = lexicalNavigationStacks
        let wasPathStack = innermostStackHasPath
        splitColumnContext = SplitColumnContext(stacks: 0, selectionTypes: [])
        lexicalNavigationStacks += 1
        innermostStackHasPath = false
        defer {
            splitColumnContext = saved
            lexicalNavigationStacks = stacks
            innermostStackHasPath = wasPathStack
        }
        let navigation = navigationEnvironment
        let savedContext = selectionLocal(.structure(navigation.context))
        let views = selectionLocal(.array(.view))
        let current = { Expr(.variable(navigation.current), type: navigation.current.type, position: at) }
        let ignorePush = selectionClosure(named: "ignorePush", parameters: [.enumeration(navigation.entry), .int], capturing: [], at: at) { _ in [] }
        let ignoreTruncate = selectionClosure(named: "ignoreTruncate", parameters: [.int], capturing: [], at: at) { _ in [] }
        let outerDismiss = Expr(.field(selectionRead(savedContext, at), NavigationContextField.dismiss.rawValue), type: navigation.type(of: .dismiss), position: at)
        let columnContext = Expr(
            .structInit(navigation.context, [
                selectionFlag(false, at),
                Expr(.arrayLiteral([]), type: navigation.entriesType, position: at),
                Expr(.arrayLiteral([]), type: .array(.int), position: at),
                selectionInteger(0, at),
                ignorePush,
                ignoreTruncate,
                outerDismiss,
            ]),
            type: .structure(navigation.context),
            position: at
        )
        let statements: [Stmt] = [
            .declare(savedContext, current()),
            .assign(target: current(), value: columnContext, position: at),
            .declare(views, childrenList(try viewBuilderChildren(closure.statements), at: at)),
            .assign(target: current(), value: selectionRead(savedContext, at), position: at),
        ]
        let result = selectionLocal(.array(.view), isMutable: true)
        return Expr(.viewStatements(statements + [.assign(target: selectionRead(result, at), value: selectionRead(views, at), position: at)], result: result), type: .array(.view), position: at)
    }

    func enterStackInsideASplitColumn() -> SplitColumnContext? {
        let saved = splitColumnContext
        splitColumnContext?.stacks += 1
        return saved
    }

    func splitColumnLink(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard let column = splitColumnContext, column.stacks == 0 else { return nil }
        let labels = call.arguments.map { $0.label?.text }
        guard let valueIndex = labels.firstIndex(of: "value"), let selected = column.selectionTypes.last else {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationLink in a NavigationSplitView column without a NavigationStack", alternative: columnLinkAlternative)
        }
        let value = try navigationValue(Array(call.arguments)[valueIndex].expression)
        guard solver.shallow(value.type) == solver.shallow(selected) else {
            throw failure(
                .typeMismatch,
                at: at,
                item: "NavigationLink(value:) of type \(solver.describe(value.type)) in a List that selects \(solver.describe(selected))",
                alternative: columnLinkAlternative
            )
        }
        let label: Expr
        if labels == ["value"], let closure = call.trailingClosure, closure.signature == nil, call.additionalTrailingClosures.isEmpty {
            label = childrenList(try viewBuilderChildren(closure.statements), at: at)
        } else if labels == [nil, "value"], call.trailingClosure == nil, let title = call.arguments.first?.expression {
            if isTextValueSyntax(title) {
                throw failure(.unsupportedSyntax, at: position(of: title), item: "NavigationLink with a Text title", alternative: "pass a string, or write NavigationLink(value:) { Text(...) }")
            }
            label = childrenList([try titleText(title, owner: "NavigationLink", at: position(of: title))], at: at)
        } else {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationLink arguments", alternative: columnLinkAlternative)
        }
        return tagNode(api: tagAPI, subject: label, value: value, includeOptional: false, at: at)
    }

    func withSelectionListType<T>(_ type: TypeRef, _ body: () throws -> T) rethrows -> T {
        splitColumnContext?.selectionTypes.append(type)
        defer { _ = splitColumnContext?.selectionTypes.popLast() }
        return try body()
    }
}
