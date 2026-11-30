import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let stateDrivenAlternative = "write .navigationDestination(isPresented: $isShowing) { Detail() } or .navigationDestination(item: $selected) { item in Detail(item: item) } on a view inside a NavigationStack"
private let contentShownElsewhere: Set<String> = ["navigationDestination", "sheet", "popover", "fullScreenCover", "alert", "confirmationDialog", "toolbar", "inspector"]
private let lazyContainerNames: Set<String> = ["List", "ForEach", "LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid", "Form", "Table", "OutlineGroup"]

private struct StateDrivenRequest {
    let label: String
    let bindingSyntax: ExprSyntax
    let closure: ClosureExprSyntax
    let itemName: String?

    var isItem: Bool { label == "item" }
    var owner: String { "navigationDestination(\(label):)" }
}

extension Resolver {
    func stateDrivenDestination(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let computedCommit = activeComputedCommit
        let computedRead = activeComputedRead?()
        activeComputedCommit = nil
        activeComputedRead = nil
        let request = try stateDrivenRequest(call, at: at)
        try checkStateDrivenPlacement(call, owner: request.owner, at: at)
        let binding = try stateDrivenBinding(request)
        guard case .stateBox(let boundType) = solver.shallow(binding.type) else { throw ResolveAbort() }
        let navigation = navigationEnvironment
        let receiverLocal = selectionLocal(.view)
        let bindingLocal = selectionLocal(binding.type)
        internalBindingLocals.insert(ObjectIdentifier(bindingLocal))
        let context = selectionLocal(.structure(navigation.context))
        let field = { (field: NavigationContextField) in
            Expr(.field(self.selectionRead(context, at), field.rawValue), type: navigation.type(of: field), position: at)
        }
        let current = { Expr(.bindingValue(self.selectionRead(bindingLocal, at)), type: boundType, position: at) }
        let wanted = { request.isItem ? Expr(.isNil(current(), negated: true), type: .bool, position: at) : current() }
        let closer = selectionClosure(named: "closeDestination", parameters: [], capturing: [bindingLocal] + (computedCommit.map { [$0] } ?? []), at: at) { _ in
            let closed = request.isItem ? Expr(.nilLiteral, type: boundType, position: at) : self.selectionFlag(false, at)
            let commit = computedCommit.map { commit -> [Stmt] in
                [.expression(Expr(.closureCall(self.selectionRead(commit, at), []), type: .void, position: at))]
            } ?? []
            return [.assign(target: current(), value: closed, position: at)] + commit
        }
        let liveValue = { computedRead.map { Expr(.closureCall(self.selectionRead($0, at), []), type: boundType, position: at) } ?? current() }
        let stillShown = selectionClosure(named: "isDestinationShown", parameters: [], result: .bool, capturing: [bindingLocal] + (computedRead.map { [$0] } ?? []), at: at) { _ in
            let value = liveValue()
            return [.returnValue(request.isItem ? Expr(.isNil(value, negated: true), type: .bool, position: at) : value, position: at)]
        }
        let id = selectionLocal(.int)
        let isWanted = selectionLocal(.bool)
        let entry = selectionLocal(.enumeration(navigation.entry), isMutable: true)
        let entryOf = { (close: Expr, shown: Expr) in
            Expr(.enumCase(navigation.entry, presentedEntryCase, [self.selectionRead(id, at), close, shown]), type: .enumeration(navigation.entry), position: at)
        }
        let placeholder = entryOf(selectionRead(navigation.noClose, at), selectionRead(navigation.notShown, at))
        let index = selectionLocal(.int)
        let serial = selectionLocal(.int)
        let shownSerial = selectionLocal(.int, isMutable: true)
        let siteClose = selectionLocal(.function(parameters: [], result: .void), isMutable: true)
        let itemCounter = selectionLocal(.int, isMutable: true)
        let screen = try stateDrivenScreen(request, navigation: navigation, context: context, index: index, serial: serial, itemCounter: itemCounter, current: current, at: at)
        let present = Expr(
            .closureCall(field(.present), [selectionRead(entry, at), selectionRead(id, at), field(.depth), selectionRead(isWanted, at)]),
            type: .int,
            position: at
        )
        let isShown = Expr(.comparison(.greaterOrEqual, selectionRead(index, at), selectionInteger(0, at)), type: .bool, position: at)
        let liveSerials = Expr(.closureCall(field(.liveSerials), []), type: .array(.int), position: at)
        let active: [Stmt] = [
            .declare(isWanted, wanted()),
            .declare(entry, placeholder),
            .declare(shownSerial, selectionInteger(-1, at)),
            .declare(siteClose, selectionRead(navigation.noClose, at)),
            .declare(itemCounter, selectionInteger(0, at)),
            whenDrawnNatively([.assign(target: selectionRead(siteClose, at), value: closer, position: at)], otherwise: [], at: at),
            .ifElse([.boolean(selectionRead(isWanted, at))], then: [
                whenDrawnNatively([], otherwise: [.assign(target: selectionRead(siteClose, at), value: closer, position: at)], at: at),
                .assign(target: selectionRead(entry, at), value: entryOf(selectionRead(siteClose, at), stillShown), position: at),
            ], otherwise: []),
            whenDrawnNatively(request.isItem ? countingItemChanges(current(), into: itemCounter, at: at) : [], otherwise: [], at: at),
            .declare(index, present),
            .ifElse([.boolean(isShown)], then: [
                .declare(serial, Expr(.subscriptGet(liveSerials, selectionRead(index, at)), type: .int, position: at)),
                .assign(target: selectionRead(shownSerial, at), value: selectionRead(serial, at), position: at),
                screen,
            ], otherwise: []),
        ]
        let built = selectionLocal(.view, isMutable: true)
        let site = Expr(
            .view(api: navigationDestinationSiteViewAPI, arguments: [
                selectionRead(receiverLocal, at), selectionRead(shownSerial, at), selectionRead(id, at), selectionRead(siteClose, at),
                selectionFlag(request.isItem, at), selectionRead(itemCounter, at),
            ]),
            type: .view,
            position: at
        )
        let inScope: [Stmt] = [
            .declare(id, nextLinkIdentity(navigation, at: at)),
        ] + active + [
            whenDrawnNatively(
                [.assign(target: selectionRead(built, at), value: site, position: at)],
                otherwise: [.assign(target: selectionRead(built, at), value: selectionRead(receiverLocal, at), position: at)],
                at: at
            ),
        ]
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        let result = selectionLocal(.view, isMutable: true)
        let outer: [Stmt] = [
            .declare(receiverLocal, receiver),
            .declare(bindingLocal, binding),
            .declare(context, selectionRead(navigation.current, at)),
            .assign(target: selectionRead(result, at), value: scoped, position: at),
        ]
        return Expr(.viewStatements(outer, result: result), type: .view, position: at)
    }

    private func stateDrivenRequest(_ call: FunctionCallExprSyntax, at: Int32) throws -> StateDrivenRequest {
        var arguments = Array(call.arguments)
        var closure = call.trailingClosure
        if closure == nil, let last = arguments.last, last.label?.text == "destination", let written = last.expression.as(ClosureExprSyntax.self) {
            closure = written
            arguments.removeLast()
        }
        guard arguments.count == 1, let argument = arguments.first, let label = argument.label?.text, let closure,
              call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of navigationDestination", alternative: stateDrivenAlternative)
        }
        let owner = "navigationDestination(\(label):)"
        guard label == "item" else {
            if closure.signature != nil || shorthandParameterCount(closure) > 0 {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) content with a parameter", alternative: stateDrivenAlternative)
            }
            return StateDrivenRequest(label: label, bindingSyntax: argument.expression, closure: closure, itemName: nil)
        }
        if closure.signature == nil, shorthandParameterCount(closure) == 1 {
            return StateDrivenRequest(label: label, bindingSyntax: argument.expression, closure: closure, itemName: shorthandElement)
        }
        guard let signature = closure.signature, case .simpleInput(let names)? = signature.parameterClause, names.count == 1,
              signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              let name = names.first?.name else {
            throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) content without one parameter", alternative: stateDrivenAlternative)
        }
        let itemName = if case .identifier(let text) = name.tokenKind { text } else { "_" }
        return StateDrivenRequest(label: label, bindingSyntax: argument.expression, closure: closure, itemName: itemName)
    }

    private func checkStateDrivenPlacement(_ call: FunctionCallExprSyntax, owner: String, at: Int32) throws {
        if lexicalNavigationStacks == 0, isInsideRootView {
            throw failure(.unsupportedMember, at: at, item: "\(owner) outside a NavigationStack", alternative: "wrap the screen in NavigationStack")
        }
        if innermostStackHasPath {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "\(owner) inside NavigationStack(path:), where SwiftUI keeps its screen above every value of the path",
                alternative: "append a value to the path and show it with navigationDestination(for:)"
            )
        }
        if isInSplitColumn {
            throw failure(.unsupportedMember, at: at, item: "\(owner) in a NavigationSplitView column without a NavigationStack", alternative: "put a NavigationStack in the column")
        }
        if let container = lazyContainer(around: call) {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "\(owner) inside \(container), a lazy container where SwiftUI documents that the stack may not see it",
                alternative: "put the modifier on the \(container) itself or on a view outside it"
            )
        }
    }

    private func lazyContainer(around call: FunctionCallExprSyntax) -> String? {
        var current = Syntax(call).parent
        while let node = current {
            if node.as(DeclSyntax.self) != nil { return nil }
            if let closure = node.as(ClosureExprSyntax.self), let container = callTaking(closure) {
                if let member = container.calledExpression.as(MemberAccessExprSyntax.self), contentShownElsewhere.contains(member.declName.baseName.text) {
                    return nil
                }
                if let name = container.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, isUnshadowedTypeName(name) {
                    if name == "NavigationLink", isDestinationClosure(closure, of: container) { return nil }
                    if lazyContainerNames.contains(name) { return name }
                }
            }
            current = node.parent
        }
        return nil
    }

    private func isDestinationClosure(_ closure: ClosureExprSyntax, of link: FunctionCallExprSyntax) -> Bool {
        if let labeled = closure.parent?.as(LabeledExprSyntax.self) {
            return labeled.label?.text == "destination"
        }
        if let element = closure.parent?.as(MultipleTrailingClosureElementSyntax.self) {
            return element.label.text == "destination"
        }
        return !link.arguments.contains { ["value", "destination"].contains($0.label?.text ?? "") }
    }

    private func callTaking(_ closure: ClosureExprSyntax) -> FunctionCallExprSyntax? {
        var node = closure.parent
        while let current = node, current.is(LabeledExprSyntax.self) || current.is(LabeledExprListSyntax.self)
            || current.is(MultipleTrailingClosureElementSyntax.self) || current.is(MultipleTrailingClosureElementListSyntax.self) {
            node = current.parent
        }
        return node?.as(FunctionCallExprSyntax.self)
    }

    private func stateDrivenBinding(_ request: StateDrivenRequest) throws -> Expr {
        let syntax = request.bindingSyntax
        let firstVariable = solver.variableCount
        let binding = try expression(syntax, expected: .stateBox(request.isItem ? .optional(solver.fresh()) : .bool))
        let type = solver.shallow(binding.type)
        if solver.isPoisoned(type) { throw ResolveAbort() }
        guard case .stateBox(let value) = type else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(request.owner) binding \(text(of: syntax))", alternative: request.isItem ? "pass a binding to an optional, as in $selected" : "pass a binding to a Bool, as in $isShowing")
        }
        if solver.isPoisoned(value) { throw ResolveAbort() }
        guard request.isItem else {
            guard solver.shallow(value) == .bool else {
                throw failure(.typeMismatch, at: position(of: syntax), item: "\(request.owner) of type \(solver.describe(value))", alternative: "bind a Bool, as in $isShowing")
            }
            return binding
        }
        guard case .optional(let wrapped) = solver.shallow(value) else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(request.owner) of type \(solver.describe(value))", alternative: "bind an optional Hashable value, as in @State private var selected: Item?")
        }
        if solver.isPoisoned(wrapped) { throw ResolveAbort() }
        if solver.isLiteralVariable(wrapped) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        requireHashableKey(wrapped, owner: "\(request.owner) value", at: position(of: syntax))
        return binding
    }

    private func stateDrivenScreen(
        _ request: StateDrivenRequest,
        navigation: NavigationEnvironment,
        context: Variable,
        index: Variable,
        serial: Variable,
        itemCounter: Variable,
        current: () -> Expr,
        at: Int32
    ) throws -> Stmt {
        try withScope {
            var item: Variable?
            if request.isItem, case .optional(let wrapped) = solver.shallow(current().type) {
                let unwrapped = selectionLocal(solver.shallow(wrapped))
                item = unwrapped
                if request.closure.signature == nil { scope.shorthandClosure = request.closure.id }
                if let name = request.itemName, name != "_" {
                    scope.variables[name] = unwrapped
                }
            }
            let screen = try pushedScreen(navigation, context: context, index: index, serial: serial, presentedWith: itemCounter, at: at) {
                self.lexicalNavigationStacks += 1
                defer { self.lexicalNavigationStacks -= 1 }
                return try self.singleScreenContent(request.closure.statements, owner: "navigationDestination", at: self.position(of: request.closure))
            }
            let unused = selectionLocal(.int, isMutable: true)
            let keyed = Expr(.keyedViewScope(key: selectionRead(serial, at), Expr(.viewStatements(screen, result: unused), type: .int, position: at)), type: .int, position: at)
            guard let item else { return .expression(keyed) }
            return .ifElse([.optionalBinding(item, current())], then: [.expression(keyed)], otherwise: [])
        }
    }

    private func countingItemChanges(_ current: Expr, into counter: Variable, at: Int32) -> [Stmt] {
        let lastItem = { Expr(.stateValue(Expr(.stateSlot(index: 1, defaultValue: current), type: .stateBox(current.type), position: at)), type: current.type, position: at) }
        let changes = { Expr(.stateValue(Expr(.stateSlot(index: 2, defaultValue: self.selectionInteger(0, at)), type: .stateBox(.int), position: at)), type: .int, position: at) }
        let unchanged = Expr(.comparison(.equal, lastItem(), current), type: .bool, position: at)
        deferredChecks.append(.equality(unchanged, operatorName: "==", position: at))
        return [
            .ifElse([.boolean(Expr(.logicalNot(unchanged), type: .bool, position: at))], then: [
                .compoundAssign(.add, target: changes(), value: selectionInteger(1, at), position: at),
            ], otherwise: []),
            .assign(target: lastItem(), value: current, position: at),
            .assign(target: selectionRead(counter, at), value: changes(), position: at),
        ]
    }

    func truncatingStack(entries: @escaping () -> Expr, serials: @escaping () -> Expr, to length: Expr, closingPresented: Bool, at: Int32) -> [Stmt] {
        let navigation = navigationEnvironment
        let closeType = TypeRef.function(parameters: [], result: .void)
        let count = { Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at) }
        let isLonger = Expr(.comparison(.greater, count(), length), type: .bool, position: at)
        let removed = selectionLocal(.enumeration(navigation.entry))
        let removeLast = Expr(.builtin(.arrayRemoveLast, [entries()]), type: .enumeration(navigation.entry), position: at)
        let removeSerial = Expr(.builtin(.arrayRemoveLast, [serials()]), type: .int, position: at)
        guard closingPresented else {
            return [.whileLoop([.boolean(isLonger)], body: [.expression(removeLast), .expression(removeSerial)], target: JumpTarget())]
        }
        let closers = selectionLocal(.array(closeType), isMutable: true)
        let close = selectionLocal(closeType)
        let row = selectionLocal(.int)
        let closersCount = Expr(.builtin(.arrayCount, [selectionRead(closers, at)]), type: .int, position: at)
        let collect = Expr(.builtin(.arrayAppend, [selectionRead(closers, at), selectionRead(close, at)]), type: .void, position: at)
        let callOne = Expr(.closureCall(Expr(.subscriptGet(selectionRead(closers, at), selectionRead(row, at)), type: closeType, position: at), []), type: .void, position: at)
        return [
            .declare(closers, Expr(.arrayLiteral([]), type: .array(closeType), position: at)),
            .whileLoop([.boolean(isLonger)], body: [
                .declare(removed, removeLast),
                .expression(removeSerial),
                .ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .binding(close), .wildcard]), selectionRead(removed, at))], then: [.expression(collect)], otherwise: []),
            ], target: JumpTarget()),
            .forRange(row, lower: selectionInteger(0, at), upper: closersCount, inclusive: false, body: [.expression(callOne)], target: JumpTarget(), position: at),
        ]
    }

    func stackPresent(_ navigation: NavigationEnvironment, entries: @escaping () -> Expr, serials: @escaping () -> Expr, drops: Variable, capturing: [Variable], at: Int32) -> Expr {
        navigationClosure(
            named: "present",
            parameters: [.enumeration(navigation.entry), .int, .int, .bool],
            result: .int,
            capturing: capturing,
            at: at
        ) { parameters in
            let read = { (variable: Variable) in self.selectionRead(variable, at) }
            let index = self.selectionLocal(.int)
            let count = { Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at) }
            let isPresent = Expr(.comparison(.greaterOrEqual, read(index), self.selectionInteger(0, at)), type: .bool, position: at)
            let isCovered = Expr(.comparison(.greater, count(), read(parameters[2])), type: .bool, position: at)
            let counter = Expr(.variable(navigation.linkCounter), type: .int, position: at)
            let lastIndex = Expr(.arithmetic(.subtract, count(), self.selectionInteger(1, at)), type: .int, position: at)
            let push: [Stmt] = [
                self.navigationReorderTrap(when: self.selectionRead(self.listFlag, at), at: at),
                .ifElse([.boolean(isPresent)], then: [
                    .assign(target: Expr(.subscriptGet(entries(), read(index)), type: .enumeration(navigation.entry), position: at), value: read(parameters[0]), position: at),
                    .returnValue(read(index), position: at),
                ], otherwise: []),
                self.droppingClosedScreens(above: read(parameters[2]), entries: entries, serials: serials, drops: drops, at: at),
                self.navigationReorderTrap(when: isCovered, at: at),
                self.navigationDepthTrap(beyond: self.pushedCount(after: entries(), at: at), at: at),
                .expression(Expr(.builtin(.arrayAppend, [entries(), read(parameters[0])]), type: .void, position: at)),
                .compoundAssign(.add, target: counter, value: self.selectionInteger(1, at), position: at),
                .expression(Expr(.builtin(.arrayAppend, [serials(), counter]), type: .void, position: at)),
                .returnValue(lastIndex, position: at),
            ]
            return [
                .declare(index, Expr(.call(navigation.presentedIndex, [entries(), read(parameters[1])]), type: .int, position: at)),
                .ifElse([.boolean(read(parameters[3]))], then: push, otherwise: []),
                .ifElse([.boolean(isPresent)], then: self.removingScreen(at: read(index), closing: false, entries: entries, serials: serials, at: at), otherwise: []),
                .returnValue(self.selectionInteger(-1, at), position: at),
            ]
        }
    }

    func removingScreen(at index: Expr, closing: Bool, entries: @escaping () -> Expr, serials: @escaping () -> Expr, at: Int32) -> [Stmt] {
        let navigation = navigationEnvironment
        let row = selectionLocal(.int, isMutable: true)
        let shown = selectionLocal(.function(parameters: [], result: .bool))
        let count = Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at)
        let element = Expr(.subscriptGet(entries(), selectionRead(row, at)), type: .enumeration(navigation.entry), position: at)
        let stillShown = Expr(.closureCall(selectionRead(shown, at), []), type: .bool, position: at)
        return [
            .declare(row, Expr(.arithmetic(.add, index, selectionInteger(1, at)), type: .int, position: at)),
            .whileLoop([.boolean(Expr(.comparison(.less, selectionRead(row, at), count), type: .bool, position: at))], body: [
                .ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .wildcard, .binding(shown)]), element)], then: [
                    navigationReorderTrap(when: stillShown, at: at),
                ], otherwise: []),
                .compoundAssign(.add, target: selectionRead(row, at), value: selectionInteger(1, at), position: at),
            ], target: JumpTarget()),
        ] + truncatingStack(entries: entries, serials: serials, to: index, closingPresented: closing, at: at)
    }

    func droppingClosedScreens(above depth: Expr, entries: @escaping () -> Expr, serials: @escaping () -> Expr, drops: Variable, at: Int32) -> Stmt {
        let navigation = navigationEnvironment
        let row = selectionLocal(.int, isMutable: true)
        let firstClosed = selectionLocal(.int, isMutable: true)
        let blocked = selectionLocal(.bool, isMutable: true)
        let shown = selectionLocal(.function(parameters: [], result: .bool))
        let count = Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at)
        let element = Expr(.subscriptGet(entries(), selectionRead(row, at)), type: .enumeration(navigation.entry), position: at)
        let stillShown = Expr(.closureCall(selectionRead(shown, at), []), type: .bool, position: at)
        let hasClosed = Expr(.comparison(.greaterOrEqual, selectionRead(firstClosed, at), selectionInteger(0, at)), type: .bool, position: at)
        let noneFound = Expr(.comparison(.less, selectionRead(firstClosed, at), selectionInteger(0, at)), type: .bool, position: at)
        let dropsScreens = Expr(.logicalAnd(hasClosed, Expr(.logicalNot(selectionRead(blocked, at)), type: .bool, position: at)), type: .bool, position: at)
        let statements: [Stmt] = [
            .declare(row, depth),
            .declare(firstClosed, selectionInteger(-1, at)),
            .declare(blocked, selectionFlag(false, at)),
            .whileLoop([.boolean(Expr(.comparison(.less, selectionRead(row, at), count), type: .bool, position: at))], body: [
                .ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .wildcard, .binding(shown)]), element)], then: [
                    .ifElse([.boolean(stillShown)], then: [
                        .ifElse([.boolean(hasClosed)], then: [.assign(target: selectionRead(blocked, at), value: selectionFlag(true, at), position: at)], otherwise: []),
                    ], otherwise: [
                        .ifElse([.boolean(noneFound)], then: [.assign(target: selectionRead(firstClosed, at), value: selectionRead(row, at), position: at)], otherwise: []),
                    ]),
                ], otherwise: []),
                .compoundAssign(.add, target: selectionRead(row, at), value: selectionInteger(1, at), position: at),
            ], target: JumpTarget()),
            .ifElse([.boolean(dropsScreens)], then: collectingDrops(entries: entries, serials: serials, to: selectionRead(firstClosed, at), into: drops, at: at), otherwise: []),
        ]
        return .ifElse([.boolean(selectionFlag(true, at))], then: statements, otherwise: [])
    }

    func collectingDrops(entries: @escaping () -> Expr, serials: @escaping () -> Expr, to length: Expr, into drops: Variable, at: Int32) -> [Stmt] {
        let navigation = navigationEnvironment
        let removed = selectionLocal(.enumeration(navigation.entry))
        let close = selectionLocal(.function(parameters: [], result: .void))
        let count = Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at)
        let isLonger = Expr(.comparison(.greater, count, length), type: .bool, position: at)
        return [
            .whileLoop([.boolean(isLonger)], body: [
                .declare(removed, Expr(.builtin(.arrayRemoveLast, [entries()]), type: .enumeration(navigation.entry), position: at)),
                .expression(Expr(.builtin(.arrayRemoveLast, [serials()]), type: .int, position: at)),
                whenDrawnNatively([], otherwise: [
                    .ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .binding(close), .wildcard]), selectionRead(removed, at))], then: [
                        .expression(Expr(.builtin(.arrayAppend, [Expr(.stateValue(selectionRead(drops, at)), type: .array(close.type), position: at), selectionRead(close, at)]), type: .void, position: at)),
                    ], otherwise: []),
                ], at: at),
            ], target: JumpTarget()),
            whenDrawnNatively([], otherwise: [
                .assign(target: selectionRead(navigation.droppedLastRender, at), value: selectionFlag(true, at), position: at),
                .compoundAssign(.add, target: selectionRead(navigation.writeBackSerial, at), value: selectionInteger(1, at), position: at),
            ], at: at),
        ]
    }

    func writingBack(_ navigation: NavigationEnvironment, drops: Variable, at: Int32) -> Expr {
        navigationClosure(named: "writeBack", parameters: [], capturing: [drops], at: at) { _ in
            let closeType = TypeRef.function(parameters: [], result: .void)
            let pending = self.selectionLocal(.array(closeType))
            let row = self.selectionLocal(.int)
            let rounds = self.selectionRead(navigation.writeBackRounds, at)
            let tooMany = Expr(.comparison(.greater, rounds, self.selectionInteger(maximumNavigationWriteBackRounds, at)), type: .bool, position: at)
            let count = Expr(.builtin(.arrayCount, [self.selectionRead(pending, at)]), type: .int, position: at)
            let callOne = Expr(.closureCall(Expr(.subscriptGet(self.selectionRead(pending, at), self.selectionRead(row, at)), type: closeType, position: at), []), type: .void, position: at)
            return [
                .compoundAssign(.add, target: rounds, value: self.selectionInteger(1, at), position: at),
                .expression(Expr(.builtin(.trapIfNavigationDidNotSettle, [tooMany]), type: .void, position: at)),
                .declare(pending, Expr(.stateValue(self.selectionRead(drops, at)), type: .array(closeType), position: at)),
                .assign(target: Expr(.stateValue(self.selectionRead(drops, at)), type: .array(closeType), position: at), value: Expr(.arrayLiteral([]), type: .array(closeType), position: at), position: at),
                .forRange(row, lower: self.selectionInteger(0, at), upper: count, inclusive: false, body: [.expression(callOne)], target: JumpTarget(), position: at),
            ]
        }
    }

    func ignoringLiveEntries(_ navigation: NavigationEnvironment, at: Int32) -> Expr {
        navigationClosure(named: "noLiveEntries", parameters: [], result: navigation.entriesType, capturing: [], at: at) { _ in
            [.returnValue(Expr(.arrayLiteral([]), type: navigation.entriesType, position: at), position: at)]
        }
    }

    func ignoringLiveSerials(at: Int32) -> Expr {
        navigationClosure(named: "noLiveSerials", parameters: [], result: .array(.int), capturing: [], at: at) { _ in
            [.returnValue(Expr(.arrayLiteral([]), type: .array(.int), position: at), position: at)]
        }
    }

    func stoppingPresent(_ navigation: NavigationEnvironment, at: Int32) -> Expr {
        navigationClosure(named: "presentNowhere", parameters: [.enumeration(navigation.entry), .int, .int, .bool], result: .int, capturing: [], at: at) { parameters in
            [
                self.navigationReorderTrap(when: self.selectionRead(parameters[3], at), at: at),
                .returnValue(self.selectionInteger(-1, at), position: at),
            ]
        }
    }

    func pathStackPresent(_ navigation: NavigationEnvironment, at: Int32) -> Expr {
        navigationClosure(named: "presentOnPath", parameters: [.enumeration(navigation.entry), .int, .int, .bool], result: .int, capturing: [], at: at) { parameters in
            [
                self.navigationReorderTrap(when: self.selectionRead(parameters[3], at), at: at),
                .returnValue(self.selectionInteger(-1, at), position: at),
            ]
        }
    }

    func unclaimedPresentedCheck(_ navigation: NavigationEnvironment, entries: @escaping () -> Expr, serials: @escaping () -> Expr, at: Int32) -> Stmt {
        let row = selectionLocal(.int)
        let shown = selectionLocal(.function(parameters: [], result: .bool))
        let element = Expr(.subscriptGet(entries(), selectionRead(row, at)), type: .enumeration(navigation.entry), position: at)
        let serial = Expr(.subscriptGet(serials(), selectionRead(row, at)), type: .int, position: at)
        let claimed = Expr(.builtin(.arrayContains, [selectionRead(navigation.claimedSerials, at), serial]), type: .bool, position: at)
        let count = Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at)
        let isOrphan: [Condition] = [
            .pattern(.enumCase(presentedEntryCase, [.wildcard, .wildcard, .binding(shown)]), element),
            .boolean(Expr(.logicalNot(claimed), type: .bool, position: at)),
        ]
        let stillShown = Expr(.closureCall(selectionRead(shown, at), []), type: .bool, position: at)
        let loop = JumpTarget()
        let orphan: [Stmt] = [navigationReorderTrap(when: stillShown, at: at)]
            + removingScreen(at: selectionRead(row, at), closing: false, entries: entries, serials: serials, at: at)
            + [.breakTo(loop)]
        return .forRange(
            row,
            lower: selectionInteger(0, at),
            upper: count,
            inclusive: false,
            body: [.ifElse(isOrphan, then: orphan, otherwise: [])],
            target: loop,
            position: at
        )
    }
}
