import EngineDiagnostics
import EngineIR
import SwiftSyntax

let splitViewAPI = -35

private let splitAlternative = "write NavigationSplitView { List(items, selection: $selected) { item in ... } } detail: { ... }"
private let columnLinkAlternative = "select rows with List(items, selection: $selected) and NavigationLink(value:) of the selection's type, show the selection in detail:, or put a NavigationStack inside the column"

private let sidebarRowWrappers: Set<String> = ["ForEach", "Section", "Group"]

struct SplitColumnContext {
    var stacks: Int
    var selectionTypes: [TypeRef]
    var selectsLinks = false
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
        if labels == ["detail"], holdsDestinationLinkList(Syntax(sidebar)) {
            return try linkSelectingSplitView(sidebar: sidebar, detail: call.additionalTrailingClosures.last?.closure, at: at)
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

    private func linkSelectingSplitView(sidebar: ClosureExprSyntax, detail: ClosureExprSyntax?, at: Int32) throws -> Expr {
        guard let detail else { throw ResolveAbort() }
        let navigation = navigationEnvironment
        let box = navigationLocal(.stateBox(.int))
        internalBindingLocals.insert(ObjectIdentifier(box))
        let savedDestination = navigationLocal(.array(.view))
        let savedFlag = navigationLocal(.bool)
        let sidebarViews = navigationLocal(.array(.view))
        let chosenDestination = navigationLocal(.array(.view))
        let chosenFlag = navigationLocal(.bool)
        let shown = navigationLocal(.array(.view), isMutable: true)
        let built = navigationLocal(.view, isMutable: true)
        let destinationGlobal = selectionRead(navigation.splitDestination, at)
        let flagGlobal = selectionRead(navigation.splitHasDestination, at)
        let sidebarColumn = try splitColumn(sidebar, at: at, linkSelection: box)
        let detailColumn = try splitColumn(detail, at: at)
        let node = Expr(.view(api: splitViewAPI, arguments: [selectionRead(sidebarViews, at), nil, selectionRead(shown, at)]), type: .view, position: at)
        let statements: [Stmt] = [
            .declare(box, Expr(.stateSlot(index: 0, defaultValue: selectionInteger(-1, at)), type: box.type, position: at)),
            .declare(savedDestination, destinationGlobal),
            .declare(savedFlag, flagGlobal),
            .assign(target: destinationGlobal, value: Expr(.arrayLiteral([]), type: .array(.view), position: at), position: at),
            .assign(target: flagGlobal, value: selectionFlag(false, at), position: at),
            .declare(sidebarViews, sidebarColumn),
            .declare(chosenDestination, destinationGlobal),
            .declare(chosenFlag, flagGlobal),
            .assign(target: destinationGlobal, value: selectionRead(savedDestination, at), position: at),
            .assign(target: flagGlobal, value: selectionRead(savedFlag, at), position: at),
            .declare(shown, Expr(.arrayLiteral([]), type: .array(.view), position: at)),
            .ifElse(
                [.boolean(selectionRead(chosenFlag, at))],
                then: [.assign(target: selectionRead(shown, at), value: selectionRead(chosenDestination, at), position: at)],
                otherwise: [.assign(target: selectionRead(shown, at), value: detailColumn, position: at)]
            ),
            .assign(target: selectionRead(built, at), value: node, position: at),
        ]
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(statements, result: built), type: .view, position: at)), type: .view, position: at)
    }

    private func splitColumn(_ closure: ClosureExprSyntax, at: Int32, linkSelection: Variable? = nil) throws -> Expr {
        let saved = splitColumnContext
        let stacks = lexicalNavigationStacks
        let wasPathStack = innermostStackHasPath
        splitColumnContext = SplitColumnContext(stacks: 0, selectionTypes: [], selectsLinks: linkSelection != nil)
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
        let push = linkSelection.map { selectLinkClosure(navigation, box: $0, at: at) }
            ?? selectionClosure(named: "ignorePush", parameters: [.enumeration(navigation.entry), .int], capturing: [], at: at) { _ in [] }
        let ignoreTruncate = selectionClosure(named: "ignoreTruncate", parameters: [.int], capturing: [], at: at) { _ in [] }
        let outerDismiss = Expr(.field(selectionRead(savedContext, at), NavigationContextField.dismiss.rawValue), type: navigation.type(of: .dismiss), position: at)
        let columnContext = Expr(
            .structInit(navigation.context, [
                selectionFlag(false, at),
                linkSelection.map { selectedLinkEntries(navigation, box: $0, at: at) } ?? Expr(.arrayLiteral([]), type: navigation.entriesType, position: at),
                Expr(.arrayLiteral([]), type: .array(.int), position: at),
                selectionInteger(0, at),
                push,
                ignoreTruncate,
                outerDismiss,
                stoppingPresent(navigation, at: at),
                ignoringLiveEntries(navigation, at: at),
                ignoringLiveSerials(at: at),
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

    private func selectedLinkValue(_ box: Variable, at: Int32) -> Expr {
        Expr(.stateValue(selectionRead(box, at)), type: .int, position: at)
    }

    private func selectedLinkEntries(_ navigation: NavigationEnvironment, box: Variable, at: Int32) -> Expr {
        let entries = selectionLocal(navigation.entriesType, isMutable: true)
        let isChosen = Expr(.comparison(.greaterOrEqual, selectedLinkValue(box, at: at), selectionInteger(0, at)), type: .bool, position: at)
        let entry = Expr(.enumCase(navigation.entry, linkEntryCase, [selectedLinkValue(box, at: at)]), type: .enumeration(navigation.entry), position: at)
        let append = Expr(.builtin(.arrayAppend, [selectionRead(entries, at), entry]), type: .void, position: at)
        return Expr(.viewStatements([
            .assign(target: selectionRead(entries, at), value: Expr(.arrayLiteral([]), type: navigation.entriesType, position: at), position: at),
            .ifElse([.boolean(isChosen)], then: [.expression(append)], otherwise: []),
        ], result: entries), type: navigation.entriesType, position: at)
    }

    private func selectLinkClosure(_ navigation: NavigationEnvironment, box: Variable, at: Int32) -> Expr {
        selectionClosure(named: "selectLink", parameters: [.enumeration(navigation.entry), .int], capturing: [box], at: at) { parameters in
            let chosen = self.selectionLocal(.int)
            return [.ifElse(
                [.pattern(.enumCase(linkEntryCase, [.binding(chosen)]), self.selectionRead(parameters[0], at))],
                then: [.assign(target: self.selectedLinkValue(box, at: at), value: self.selectionRead(chosen, at), position: at)],
                otherwise: []
            )]
        }
    }

    var isInsideSplitSidebarLinkList: Bool {
        guard let column = splitColumnContext else { return false }
        return column.selectsLinks && column.stacks == 0 && isInsideLinkSelectionList
    }

    func splitDetailDestination(_ navigation: NavigationEnvironment, destination: () throws -> Expr, at: Int32) throws -> [Stmt] {
        let column = splitColumnContext
        let wasInsideList = isInsideLinkSelectionList
        splitColumnContext = SplitColumnContext(stacks: 0, selectionTypes: [])
        isInsideLinkSelectionList = false
        defer {
            splitColumnContext = column
            isInsideLinkSelectionList = wasInsideList
        }
        let views = selectionLocal(.array(.view))
        return [
            .declare(views, try destination()),
            .assign(target: selectionRead(navigation.splitDestination, at), value: selectionRead(views, at), position: at),
            .assign(target: selectionRead(navigation.splitHasDestination, at), value: selectionFlag(true, at), position: at),
        ]
    }

    func isLinkSelectingList(_ call: FunctionCallExprSyntax) -> Bool {
        guard let column = splitColumnContext, column.selectsLinks, column.stacks == 0, !isInsideLinkSelectionList else { return false }
        return holdsDestinationLink(Syntax(call))
    }

    func linkSelectionList(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let alternative = "write List { NavigationLink { Detail() } label: { Row() } } or List(items) { item in NavigationLink(...) }"
        let wasInsideList = isInsideLinkSelectionList
        let outerListSyntax = linkSelectionListSyntax
        isInsideLinkSelectionList = true
        linkSelectionListSyntax = call.id
        defer {
            isInsideLinkSelectionList = wasInsideList
            linkSelectionListSyntax = outerListSyntax
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let rows: Expr
        if call.arguments.isEmpty, let content = call.trailingClosure, content.signature == nil, call.additionalTrailingClosures.isEmpty {
            rows = childrenList(try viewBuilderChildren(content.statements), at: at)
        } else if call.arguments.count <= 2, call.arguments.first?.label == nil, call.trailingClosure != nil {
            rows = childrenList([try forEachView(call, name: "List", at: at)], at: at)
        } else {
            throw failure(.unsupportedSyntax, at: at, item: "List arguments in a NavigationSplitView sidebar with NavigationLinks", alternative: alternative)
        }
        let navigation = navigationEnvironment
        let context = selectionLocal(.structure(navigation.context))
        let push = Expr(.field(selectionRead(context, at), NavigationContextField.push.rawValue), type: navigation.type(of: .push), position: at)
        let noLink = Expr(.enumCase(navigation.entry, linkEntryCase, [selectionInteger(-1, at)]), type: .enumeration(navigation.entry), position: at)
        let clear = selectionClosure(named: "clearLinkSelection", parameters: [], capturing: [context], at: at) { _ in
            [.expression(Expr(.closureCall(push, [noLink, self.selectionInteger(linkEntryCase, at)]), type: .void, position: at))]
        }
        nextPickerIdentity += 1
        let node = Expr(.view(api: selectionListAPI, arguments: [rows, clear, selectionInteger(nextPickerIdentity, at), selectionFlag(false, at), selectionFlag(true, at)]), type: .view, position: at)
        let result = selectionLocal(.view, isMutable: true)
        return Expr(.viewStatements([
            .declare(context, selectionRead(navigationEnvironment.current, at)),
            .assign(target: selectionRead(result, at), value: insideList(node, at: at), position: at),
        ], result: result), type: .view, position: at)
    }

    var isInSplitColumn: Bool {
        splitColumnContext.map { $0.stacks == 0 } ?? false
    }

    func rejectSidebarLinkInsideARow(_ call: FunctionCallExprSyntax, at: Int32) throws {
        guard let list = linkSelectionListSyntax else { return }
        var child = Syntax(call)
        var current = call.parent
        while let node = current, node.id != list {
            if let container = node.as(FunctionCallExprSyntax.self), container.calledExpression.id != child.id,
               let name = container.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, !sidebarRowWrappers.contains(name) {
                throw failure(
                    .unsupportedSyntax,
                    at: at,
                    item: "NavigationLink inside \(name) in a NavigationSplitView sidebar row",
                    alternative: "make the link the row, as in NavigationLink { Detail() } label: { \(name) { ... } }"
                )
            }
            child = node
            current = node.parent
        }
    }

    func enterStackInsideASplitColumn() -> SplitColumnContext? {
        let saved = splitColumnContext
        splitColumnContext?.stacks += 1
        return saved
    }

    func splitColumnLink(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard let column = splitColumnContext, column.stacks == 0 else { return nil }
        let labels = call.arguments.map { $0.label?.text }
        if isInsideSplitSidebarLinkList, !labels.contains("value") {
            return nil
        }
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
        return tagNode(api: tagAPI, subject: label, value: value, includeOptional: false, drawsAsLink: true, at: at)
    }

    func withSelectionListType<T>(_ type: TypeRef, _ body: () throws -> T) rethrows -> T {
        splitColumnContext?.selectionTypes.append(type)
        defer { _ = splitColumnContext?.selectionTypes.popLast() }
        return try body()
    }
}

private final class DestinationLinkFinder: SyntaxVisitor {
    let wantsList: Bool
    var found = false
    private var lists = 0

    init(wantsList: Bool) {
        self.wantsList = wantsList
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        guard !found else { return .skipChildren }
        switch node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text {
        case "NavigationStack", "NavigationSplitView":
            return .skipChildren
        case "NavigationLink":
            if (!wantsList || lists > 0), !node.arguments.contains(where: { $0.label?.text == "value" }) {
                found = true
            }
            return .skipChildren
        case "List":
            lists += 1
        default:
            break
        }
        return .visitChildren
    }

    override func visitPost(_ node: FunctionCallExprSyntax) {
        if node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "List" {
            lists -= 1
        }
    }
}

extension Resolver {
    func holdsDestinationLinkList(_ syntax: Syntax) -> Bool {
        let finder = DestinationLinkFinder(wantsList: true)
        finder.walk(syntax)
        return finder.found
    }

    func holdsDestinationLink(_ syntax: Syntax) -> Bool {
        let finder = DestinationLinkFinder(wantsList: false)
        finder.walk(syntax)
        return finder.found
    }
}
