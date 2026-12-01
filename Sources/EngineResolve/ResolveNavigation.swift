import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let navigationContainerAPI = -19
let navigationScreenAPI = -20
let navigationTitleAPI = -21
let navigationLinkAPI = -22

let linkEntryCase = 0
let maximumPushedScreens = 256
let maximumNavigationWriteBackRounds = 8
let presentedEntryCase = 1

enum NavigationContextField: Int, CaseIterable {
    case isActive
    case entries
    case serials
    case depth
    case push
    case truncate
    case dismiss
    case present
    case liveEntries
    case liveSerials
}

final class NavigationEnvironment {
    let entry = EnumDecl(name: "NavigationEntry")
    let context = StructDecl(name: "NavigationContext")
    let dismissAction = StructDecl(name: "DismissAction")
    let current: Variable
    let screens: Variable
    let screenSerials: Variable
    let claimedSerials: Variable
    let destinationCases: Variable
    let linkCounter: Variable
    let splitDestination: Variable
    let splitHasDestination: Variable
    let noClose: Variable
    let notShown: Variable
    let screensThisRender: Variable
    let writeBackSerial: Variable
    let droppedLastRender: Variable
    let writeBackRounds: Variable
    let drawsNatively: Variable
    let linkIndex: FunctionDecl
    let firstPresentedIndex: FunctionDecl
    let presentedIndex: FunctionDecl
    let coveringScreenIndex: FunctionDecl
    var functions: [FunctionDecl] = []
    var declarations: [Stmt] = []
    var valueCases: [TypeRef: Int] = [:]

    init(main: FunctionDecl) {
        entry.cases = [
            EnumCaseDecl(name: "link", index: linkEntryCase, payload: [EnumPayloadField(label: nil, type: .int)]),
            EnumCaseDecl(name: "presented", index: presentedEntryCase, payload: [
                EnumPayloadField(label: nil, type: .int),
                EnumPayloadField(label: nil, type: .function(parameters: [], result: .void)),
                EnumPayloadField(label: nil, type: .function(parameters: [], result: .bool)),
            ]),
        ]
        current = Variable(name: "navigation.context", isMutable: true, type: .structure(context), owner: main)
        screens = Variable(name: "navigation.screens", isMutable: true, type: .array(.view), owner: main)
        screenSerials = Variable(name: "navigation.screenSerials", isMutable: true, type: .array(.int), owner: main)
        claimedSerials = Variable(name: "navigation.claimedSerials", isMutable: true, type: .array(.int), owner: main)
        destinationCases = Variable(name: "navigation.destinationCases", isMutable: true, type: .array(.int), owner: main)
        linkCounter = Variable(name: "navigation.links", isMutable: true, type: .int, owner: main)
        splitDestination = Variable(name: "navigation.splitDestination", isMutable: true, type: .array(.view), owner: main)
        splitHasDestination = Variable(name: "navigation.splitHasDestination", isMutable: true, type: .bool, owner: main)
        noClose = Variable(name: "navigation.noClose", isMutable: false, type: .function(parameters: [], result: .void), owner: main)
        notShown = Variable(name: "navigation.notShown", isMutable: false, type: .function(parameters: [], result: .bool), owner: main)
        screensThisRender = Variable(name: "navigation.screensThisRender", isMutable: true, type: .int, owner: main)
        writeBackSerial = Variable(name: "navigation.writeBackSerial", isMutable: true, type: .int, owner: main)
        droppedLastRender = Variable(name: "navigation.droppedLastRender", isMutable: true, type: .bool, owner: main)
        writeBackRounds = Variable(name: "navigation.writeBackRounds", isMutable: true, type: .int, owner: main)
        drawsNatively = Variable(name: "navigation.drawsNatively", isMutable: false, type: .bool, owner: main)
        linkIndex = FunctionDecl(name: "navigationLinkIndex", position: 0)
        presentedIndex = FunctionDecl(name: "navigationPresentedIndex", position: 0)
        coveringScreenIndex = FunctionDecl(name: "navigationCoveringScreenIndex", position: 0)
        firstPresentedIndex = FunctionDecl(name: "navigationFirstPresentedIndex", position: 0)
        for variable in [current, screens, screenSerials, claimedSerials, destinationCases, linkCounter, splitDestination, splitHasDestination, noClose, notShown, screensThisRender, writeBackSerial, droppedLastRender, writeBackRounds, drawsNatively] {
            variable.isGlobal = true
            variable.isFileScope = true
        }
        let entries = TypeRef.array(.enumeration(entry))
        let fieldTypes: [NavigationContextField: TypeRef] = [
            .isActive: .bool,
            .entries: entries,
            .serials: .array(.int),
            .depth: .int,
            .push: .function(parameters: [.enumeration(entry), .int], result: .void),
            .truncate: .function(parameters: [.int], result: .void),
            .dismiss: .function(parameters: [], result: .void),
            .present: .function(parameters: [.enumeration(entry), .int, .int, .bool], result: .int),
            .liveEntries: .function(parameters: [], result: entries),
            .liveSerials: .function(parameters: [], result: .array(.int)),
        ]
        context.fields = NavigationContextField.allCases.map { field in
            StructField(name: "\(field)", isMutable: false, type: fieldTypes[field] ?? .void, hasDefault: false)
        }
        let action = StructField(name: "dismiss.action", isMutable: false, type: .function(parameters: [], result: .void), hasDefault: false)
        dismissAction.fields = [action]
    }

    var navigationGlobalsSavedByEachStack: [Variable] {
        [screens, screenSerials, claimedSerials, destinationCases]
    }

    var entriesType: TypeRef {
        .array(.enumeration(entry))
    }

    func type(of field: NavigationContextField) -> TypeRef {
        context.fields[field.rawValue].type
    }
}

extension Resolver {
    var navigationEnvironment: NavigationEnvironment {
        if let navigation { return navigation }
        let made = NavigationEnvironment(main: main)
        navigation = made
        buildNavigationDefaults(made)
        return made
    }

    func outsideList(_ expression: Expr, at: Int32) -> Expr {
        let flag = listFlag
        let saved = navigationLocal(.bool)
        let result = navigationLocal(expression.type, isMutable: true)
        return Expr(.viewStatements([
            .declare(saved, read(flag, at)),
            .assign(target: read(flag, at), value: literal(false, at), position: at),
            .assign(target: read(result, at), value: expression, position: at),
            .assign(target: read(flag, at), value: read(saved, at), position: at),
        ], result: result), type: expression.type, position: at)
    }

    var navigationPassReset: [Stmt] {
        guard let navigation else { return [] }
        return [.assign(target: read(navigation.screensThisRender, 0), value: integer(0, 0), position: 0)]
    }

    func resetNavigationEachRender(rootView: FunctionDecl?) {
        guard let navigation, let rootView else { return }
        let settled = Expr(.logicalNot(read(navigation.droppedLastRender, 0)), type: .bool, position: 0)
        rootView.body = navigationPassReset + [
            .ifElse([.boolean(settled)], then: [.assign(target: read(navigation.writeBackRounds, 0), value: integer(0, 0), position: 0)], otherwise: []),
            .assign(target: read(navigation.droppedLastRender, 0), value: literal(false, 0), position: 0),
        ] + rootView.body
    }

    func finishNavigation() {
        if let navigationListFlag {
            main.body = [.declare(navigationListFlag, literal(false, 0))] + main.body
        }
        guard let navigation else { return }
        main.body = navigation.declarations + main.body
        allFunctions += navigation.functions
    }

    private func buildNavigationDefaults(_ navigation: NavigationEnvironment) {
        let at: Int32 = 0
        let ignorePush = detachedClosure(named: "ignorePush", parameters: [.enumeration(navigation.entry), .int], navigation: navigation) { _ in [] }
        let ignoreTruncate = detachedClosure(named: "ignoreTruncate", parameters: [.int], navigation: navigation) { _ in [] }
        let ignoreDismiss = detachedClosure(named: "ignoreDismiss", parameters: [], navigation: navigation) { _ in [] }
        let ignorePresent = detachedClosure(named: "ignorePresent", parameters: [.enumeration(navigation.entry), .int, .int, .bool], result: .int, navigation: navigation) { _ in
            [.returnValue(self.integer(-1, at), position: at)]
        }
        let ignoreLiveEntries = detachedClosure(named: "noLiveEntries", parameters: [], result: navigation.entriesType, navigation: navigation) { _ in
            [.returnValue(Expr(.arrayLiteral([]), type: navigation.entriesType, position: at), position: at)]
        }
        let ignoreLiveSerials = detachedClosure(named: "noLiveSerials", parameters: [], result: .array(.int), navigation: navigation) { _ in
            [.returnValue(Expr(.arrayLiteral([]), type: .array(.int), position: at), position: at)]
        }
        let inactive = Expr(
            .structInit(navigation.context, [
                literal(false, at),
                Expr(.arrayLiteral([]), type: navigation.entriesType, position: at),
                Expr(.arrayLiteral([]), type: .array(.int), position: at),
                integer(0, at),
                ignorePush,
                ignoreTruncate,
                ignoreDismiss,
                ignorePresent,
                ignoreLiveEntries,
                ignoreLiveSerials,
            ]),
            type: .structure(navigation.context),
            position: at
        )
        navigation.declarations = [
            .declare(navigation.current, inactive),
            .declare(navigation.screens, Expr(.arrayLiteral([]), type: .array(.view), position: at)),
            .declare(navigation.screenSerials, Expr(.arrayLiteral([]), type: .array(.int), position: at)),
            .declare(navigation.claimedSerials, Expr(.arrayLiteral([]), type: .array(.int), position: at)),
            .declare(navigation.destinationCases, Expr(.arrayLiteral([]), type: .array(.int), position: at)),
            .declare(navigation.linkCounter, integer(0, at)),
            .declare(navigation.splitDestination, Expr(.arrayLiteral([]), type: .array(.view), position: at)),
            .declare(navigation.splitHasDestination, literal(false, at)),
            .declare(navigation.noClose, detachedClosure(named: "noClose", parameters: [], navigation: navigation) { _ in [] }),
            .declare(navigation.notShown, detachedClosure(named: "notShown", parameters: [], result: .bool, navigation: navigation) { _ in
                [.returnValue(self.literal(false, at), position: at)]
            }),
            .declare(navigation.screensThisRender, integer(0, at)),
            .declare(navigation.writeBackSerial, integer(0, at)),
            .declare(navigation.droppedLastRender, literal(false, at)),
            .declare(navigation.writeBackRounds, integer(0, at)),
            .declare(navigation.drawsNatively, library(.nativeNavigation, [integer(nativeNavigationQuery, at)], .bool, at: at)),
        ]
        buildLinkIndex(navigation)
        buildFirstPresentedIndex(navigation)
        buildPresentedIndex(navigation)
        buildCoveringScreenIndex(navigation)
    }

    private func detachedClosure(
        named name: String,
        parameters: [TypeRef],
        result: TypeRef = .void,
        navigation: NavigationEnvironment,
        body: ([Variable]) -> [Stmt]
    ) -> Expr {
        let function = FunctionDecl(name: name, position: 0)
        function.parent = main
        function.result = result
        let variables = parameters.map { Variable(name: "", isMutable: false, type: $0, owner: function) }
        function.parameters = variables.map { Parameter(label: nil, variable: $0, defaultValue: nil) }
        function.body = body(variables)
        navigation.functions.append(function)
        return Expr(.closure(function), type: function.functionType, position: 0)
    }

    private func buildLinkIndex(_ navigation: NavigationEnvironment) {
        let at: Int32 = 0
        let function = navigation.linkIndex
        function.result = .int
        let entries = Variable(name: "entries", isMutable: false, type: navigation.entriesType, owner: function)
        let id = Variable(name: "id", isMutable: false, type: .int, owner: function)
        function.parameters = [Parameter(label: nil, variable: entries, defaultValue: nil), Parameter(label: nil, variable: id, defaultValue: nil)]
        let index = Variable(name: "index", isMutable: false, type: .int, owner: function)
        let found = Variable(name: "found", isMutable: false, type: .int, owner: function)
        let element = Expr(.subscriptGet(read(entries, at), read(index, at)), type: .enumeration(navigation.entry), position: at)
        let matches: [Condition] = [
            .pattern(.enumCase(linkEntryCase, [.binding(found)]), element),
            .boolean(Expr(.comparison(.equal, read(found, at), read(id, at)), type: .bool, position: at)),
        ]
        let count = Expr(.builtin(.arrayCount, [read(entries, at)]), type: .int, position: at)
        function.body = [
            .forRange(
                index,
                lower: integer(0, at),
                upper: count,
                inclusive: false,
                body: [.ifElse(matches, then: [.returnValue(read(index, at), position: at)], otherwise: [])],
                target: JumpTarget(),
                position: at
            ),
            .returnValue(integer(-1, at), position: at),
        ]
        navigation.functions.append(function)
    }

    private func buildPresentedIndex(_ navigation: NavigationEnvironment) {
        let at: Int32 = 0
        let function = navigation.presentedIndex
        function.result = .int
        let entries = Variable(name: "entries", isMutable: false, type: navigation.entriesType, owner: function)
        let id = Variable(name: "id", isMutable: false, type: .int, owner: function)
        function.parameters = [Parameter(label: nil, variable: entries, defaultValue: nil), Parameter(label: nil, variable: id, defaultValue: nil)]
        let index = Variable(name: "index", isMutable: false, type: .int, owner: function)
        let found = Variable(name: "found", isMutable: false, type: .int, owner: function)
        let element = Expr(.subscriptGet(read(entries, at), read(index, at)), type: .enumeration(navigation.entry), position: at)
        let matches: [Condition] = [
            .pattern(.enumCase(presentedEntryCase, [.binding(found), .wildcard, .wildcard]), element),
            .boolean(Expr(.comparison(.equal, read(found, at), read(id, at)), type: .bool, position: at)),
        ]
        let count = Expr(.builtin(.arrayCount, [read(entries, at)]), type: .int, position: at)
        function.body = [
            .forRange(
                index,
                lower: integer(0, at),
                upper: count,
                inclusive: false,
                body: [.ifElse(matches, then: [.returnValue(read(index, at), position: at)], otherwise: [])],
                target: JumpTarget(),
                position: at
            ),
            .returnValue(integer(-1, at), position: at),
        ]
        navigation.functions.append(function)
    }

    private func buildFirstPresentedIndex(_ navigation: NavigationEnvironment) {
        let at: Int32 = 0
        let function = navigation.firstPresentedIndex
        function.result = .int
        let entries = Variable(name: "entries", isMutable: false, type: navigation.entriesType, owner: function)
        function.parameters = [Parameter(label: nil, variable: entries, defaultValue: nil)]
        let index = Variable(name: "index", isMutable: false, type: .int, owner: function)
        let element = Expr(.subscriptGet(read(entries, at), read(index, at)), type: .enumeration(navigation.entry), position: at)
        let count = Expr(.builtin(.arrayCount, [read(entries, at)]), type: .int, position: at)
        function.body = [
            .forRange(
                index,
                lower: integer(0, at),
                upper: count,
                inclusive: false,
                body: [.ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .wildcard, .wildcard]), element)], then: [.returnValue(read(index, at), position: at)], otherwise: [])],
                target: JumpTarget(),
                position: at
            ),
            .returnValue(integer(-1, at), position: at),
        ]
        navigation.functions.append(function)
    }

    func whenDrawnNatively(_ native: [Stmt], otherwise contained: [Stmt], at: Int32) -> Stmt {
        .ifElse([.boolean(read(navigationEnvironment.drawsNatively, at))], then: native, otherwise: contained)
    }

    private func buildCoveringScreenIndex(_ navigation: NavigationEnvironment) {
        let at: Int32 = 0
        let function = navigation.coveringScreenIndex
        function.result = .int
        let entries = Variable(name: "entries", isMutable: false, type: navigation.entriesType, owner: function)
        let from = Variable(name: "from", isMutable: false, type: .int, owner: function)
        function.parameters = [Parameter(label: nil, variable: entries, defaultValue: nil), Parameter(label: nil, variable: from, defaultValue: nil)]
        let index = Variable(name: "index", isMutable: true, type: .int, owner: function)
        let element = Expr(.subscriptGet(read(entries, at), read(index, at)), type: .enumeration(navigation.entry), position: at)
        let count = Expr(.builtin(.arrayCount, [read(entries, at)]), type: .int, position: at)
        let found: [Stmt] = [.returnValue(read(index, at), position: at)]
        function.body = [
            .declare(index, read(from, at)),
            .whileLoop([.boolean(Expr(.comparison(.less, read(index, at), count), type: .bool, position: at))], body: [
                .ifElse([.pattern(.enumCase(linkEntryCase, [.wildcard]), element)], then: found, otherwise: []),
                .ifElse([.pattern(.enumCase(presentedEntryCase, [.wildcard, .wildcard, .wildcard]), element)], then: found, otherwise: []),
                .compoundAssign(.add, target: read(index, at), value: integer(1, at), position: at),
            ], target: JumpTarget()),
            .returnValue(integer(-1, at), position: at),
        ]
        navigation.functions.append(function)
    }

    func navigationReorderTrap(when condition: Expr, at: Int32) -> Stmt {
        .expression(Expr(.builtin(.trapIfNavigationWouldReorder, [condition]), type: .void, position: at))
    }

    func navigationDepthTrap(beyond count: Expr, at: Int32) -> Stmt {
        let isTooDeep = Expr(.comparison(.greater, count, integer(maximumPushedScreens, at)), type: .bool, position: at)
        return .expression(Expr(.builtin(.trapIfNavigationTooDeep, [isTooDeep]), type: .void, position: at))
    }

    func pushedCount(after entries: Expr, at: Int32) -> Expr {
        Expr(.arithmetic(.add, Expr(.builtin(.arrayCount, [entries]), type: .int, position: at), integer(1, at)), type: .int, position: at)
    }

    func navigationStack(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let path = try navigationPath(call)
        guard call.arguments.count == (path == nil ? 0 : 1), call.additionalTrailingClosures.isEmpty, let content = call.trailingClosure,
              content.signature == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationStack arguments", alternative: "write NavigationStack { content } or NavigationStack(path: $path) { content }")
        }
        let navigation = navigationEnvironment
        viewDepth += 1
        lexicalNavigationStacks += 1
        let column = enterStackInsideASplitColumn()
        let wasPathStack = innermostStackHasPath
        innermostStackHasPath = path != nil
        defer {
            viewDepth -= 1
            lexicalNavigationStacks -= 1
            splitColumnContext = column
            innermostStackHasPath = wasPathStack
        }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let root = try singleScreenContent(content.statements, owner: "NavigationStack", at: at)
        let box = navigationLocal(.stateBox(navigation.entriesType))
        let serialBox = navigationLocal(.stateBox(.array(.int)))
        let acceptedBox = navigationLocal(.stateBox(.array(.int)))
        internalBindingLocals.insert(ObjectIdentifier(box))
        internalBindingLocals.insert(ObjectIdentifier(serialBox))
        internalBindingLocals.insert(ObjectIdentifier(acceptedBox))
        let entries = { Expr(.stateValue(self.read(box, at)), type: navigation.entriesType, position: at) }
        let serials = { Expr(.stateValue(self.read(serialBox, at)), type: .array(.int), position: at) }
        let accepted = { Expr(.stateValue(self.read(acceptedBox, at)), type: .array(.int), position: at) }
        let count = { Expr(.builtin(.arrayCount, [entries()]), type: .int, position: at) }
        let push = navigationLocal(navigation.type(of: .push))
        let truncate = navigationLocal(navigation.type(of: .truncate))
        let saved = navigationLocal(.structure(navigation.context))
        let rootViews = navigationLocal(.array(.view))
        let collected = navigationLocal(.array(.view))
        let built = navigationLocal(.view, isMutable: true)
        let pathLocal = path.map { navigationLocal($0.binding.type) }
        let pushClosure = path.flatMap { path in pathLocal.map { pathPush(path, binding: $0, accepted: acceptedBox, at: at) } }
            ?? navigationClosure(named: "push", parameters: [.enumeration(navigation.entry), .int], capturing: [box, serialBox, acceptedBox], at: at) { parameters in
            let counter = self.read(navigation.linkCounter, at)
            let isValue = Expr(.comparison(.notEqual, self.read(parameters[1], at), self.integer(linkEntryCase, at)), type: .bool, position: at)
            let covering = Expr(.call(navigation.coveringScreenIndex, [entries(), self.integer(0, at)]), type: .int, position: at)
            let isCovered = Expr(.comparison(.greaterOrEqual, covering, self.integer(0, at)), type: .bool, position: at)
            let append: [Stmt] = [
                self.navigationReorderTrap(when: Expr(.logicalAnd(isValue, isCovered), type: .bool, position: at), at: at),
                self.navigationDepthTrap(beyond: self.pushedCount(after: entries(), at: at), at: at),
                .expression(Expr(.builtin(.arrayAppend, [entries(), self.read(parameters[0], at)]), type: .void, position: at)),
                .compoundAssign(.add, target: counter, value: self.integer(1, at), position: at),
                .expression(Expr(.builtin(.arrayAppend, [serials(), self.read(navigation.linkCounter, at)]), type: .void, position: at)),
            ]
            let pushedLink = self.navigationLocal(.int)
            let isPushedLink: [Condition] = [
                .pattern(.enumCase(linkEntryCase, [.binding(pushedLink)]), self.read(parameters[0], at)),
                .boolean(Expr(
                    .comparison(.greaterOrEqual, Expr(.call(navigation.linkIndex, [entries(), self.read(pushedLink, at)]), type: .int, position: at), self.integer(0, at)),
                    type: .bool,
                    position: at
                )),
            ]
            let isAccepted = self.isAcceptedEntry(caseIndex: parameters[1], accepted: accepted(), at: at)
            return [.ifElse(isPushedLink, then: [], otherwise: [.ifElse([.boolean(isAccepted)], then: append, otherwise: [])])]
        }
        let truncateClosure = path.flatMap { path in pathLocal.map { pathTruncate(path, binding: $0, at: at) } }
            ?? navigationClosure(named: "truncate", parameters: [.int], capturing: [box, serialBox], at: at) { parameters in
            self.truncatingStack(entries: entries, serials: serials, to: self.read(parameters[0], at), closingPresented: true, at: at)
        }
        let dropsType = TypeRef.array(.function(parameters: [], result: .void))
        let drops = navigationLocal(.stateBox(dropsType))
        internalBindingLocals.insert(ObjectIdentifier(drops))
        let presentClosure = path == nil
            ? stackPresent(navigation, entries: entries, serials: serials, drops: drops, capturing: [box, serialBox, drops], at: at)
            : pathStackPresent(navigation, at: at)
        let liveEntriesClosure = navigationClosure(named: "liveEntries", parameters: [], result: navigation.entriesType, capturing: [box], at: at) { _ in
            [.returnValue(entries(), position: at)]
        }
        let liveSerialsClosure = navigationClosure(named: "liveSerials", parameters: [], result: .array(.int), capturing: [serialBox], at: at) { _ in
            [.returnValue(serials(), position: at)]
        }
        let present = navigationLocal(navigation.type(of: .present))
        let liveEntries = navigationLocal(navigation.type(of: .liveEntries))
        let liveSerials = navigationLocal(navigation.type(of: .liveSerials))
        let back = navigationClosure(named: "back", parameters: [], capturing: [truncate, box], at: at) { _ in
            let isPushed = Expr(.comparison(.greater, count(), self.integer(0, at)), type: .bool, position: at)
            let oneLess = Expr(.arithmetic(.subtract, count(), self.integer(1, at)), type: .int, position: at)
            let call = Expr(.closureCall(self.read(truncate, at), [oneLess]), type: .void, position: at)
            return [.ifElse([.boolean(isPushed)], then: [.expression(call)], otherwise: [])]
        }
        let outerDismiss = Expr(.field(read(saved, at), NavigationContextField.dismiss.rawValue), type: navigation.type(of: .dismiss), position: at)
        let rootContext = Expr(
            .structInit(navigation.context, [
                literal(true, at), entries(), serials(), integer(0, at), read(push, at), read(truncate, at), outerDismiss, read(present, at), read(liveEntries, at), read(liveSerials, at),
            ]),
            type: .structure(navigation.context),
            position: at
        )
        let collectedSerials = navigationLocal(.array(.int))
        let collectedCases = navigationLocal(.array(.int))
        let takenCases = navigationLocal(.array(.int), isMutable: true)
        let savedGlobals = navigation.navigationGlobalsSavedByEachStack.map { navigationLocal($0.type) }
        let row = navigationLocal(.int)
        let screenRows = Expr(
            .forEachViews(
                element: row,
                source: .range(lower: integer(0, at), upper: Expr(.builtin(.arrayCount, [read(collected, at)]), type: .int, position: at), inclusive: false),
                id: Expr(.subscriptGet(read(collectedSerials, at), read(row, at)), type: .int, position: at),
                idKind: engineRowIdentity,
                body: [Expr(.subscriptGet(read(collected, at), read(row, at)), type: .view, position: at)]
            ),
            type: .view,
            position: at
        )
        let screens = Expr(.arrayLiteral([screenRows]), type: .array(.view), position: at)
        let writeBack = writingBack(navigation, drops: drops, at: at)
        let hasWriteBacks = Expr(.logicalNot(Expr(.builtin(.arrayIsEmpty, [Expr(.stateValue(read(drops, at)), type: dropsType, position: at)]), type: .bool, position: at)), type: .bool, position: at)
        let containerArguments: [Expr?] = [read(rootViews, at), screens, count(), back, writeBack, hasWriteBacks, read(navigation.writeBackSerial, at), read(takenCases, at)]
        let node = Expr(.view(api: navigationContainerAPI, arguments: containerArguments), type: .view, position: at)
        let nativeNode = Expr(.view(api: navigationContainerAPI, arguments: containerArguments + [literal(true, at)]), type: .view, position: at)
        let inScope: [Stmt] = [
            .declare(box, Expr(.stateSlot(index: 0, defaultValue: Expr(.arrayLiteral([]), type: navigation.entriesType, position: at)), type: box.type, position: at)),
            .declare(serialBox, Expr(.stateSlot(index: 1, defaultValue: Expr(.arrayLiteral([]), type: .array(.int), position: at)), type: serialBox.type, position: at)),
            .declare(acceptedBox, Expr(.stateSlot(index: 2, defaultValue: Expr(.arrayLiteral([]), type: .array(.int), position: at)), type: acceptedBox.type, position: at)),
        ] + pathReconciliation(path, binding: pathLocal, entries: box, serials: serialBox, at: at) + [
            .declare(drops, Expr(.stateSlot(index: 3, defaultValue: Expr(.arrayLiteral([]), type: dropsType, position: at)), type: drops.type, position: at)),
            .declare(push, pushClosure),
            .declare(truncate, truncateClosure),
            .declare(present, presentClosure),
            .declare(liveEntries, liveEntriesClosure),
            .declare(liveSerials, liveSerialsClosure),
            .declare(saved, read(navigation.current, at)),
        ] + zip(navigation.navigationGlobalsSavedByEachStack, savedGlobals).flatMap { global, local -> [Stmt] in
            [
                .declare(local, read(global, at)),
                .assign(target: read(global, at), value: Expr(.arrayLiteral([]), type: global.type, position: at), position: at),
            ]
        } + [
            .assign(target: read(navigation.current, at), value: rootContext, position: at),
            .declare(rootViews, outsideList(root, at: at)),
        ] + (path == nil ? [unclaimedPresentedCheck(navigation, entries: entries, serials: serials, at: at)] : []) + [
            .declare(collected, read(navigation.screens, at)),
            .declare(collectedSerials, read(navigation.screenSerials, at)),
            .declare(collectedCases, read(navigation.destinationCases, at)),
            .assign(target: accepted(), value: read(collectedCases, at), position: at),
        ] + casesTakenByPushes(from: collectedCases, into: takenCases, pathCase: path?.caseIndex, at: at) + [
            .assign(target: read(navigation.current, at), value: read(saved, at), position: at),
        ] + zip(navigation.navigationGlobalsSavedByEachStack, savedGlobals).map { global, local -> Stmt in
            .assign(target: read(global, at), value: read(local, at), position: at)
        } + [
            whenDrawnNatively(
                [.assign(target: read(built, at), value: nativeNode, position: at)],
                otherwise: [.assign(target: read(built, at), value: node, position: at)],
                at: at
            ),
        ]
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
    }

    private func casesTakenByPushes(from collected: Variable, into taken: Variable, pathCase: Int?, at: Int32) -> [Stmt] {
        let row = navigationLocal(.int)
        let entryCase = navigationLocal(.int)
        let count = Expr(.builtin(.arrayCount, [read(collected, at)]), type: .int, position: at)
        let isNew = Expr(.logicalNot(Expr(.builtin(.arrayContains, [read(taken, at), read(entryCase, at)]), type: .bool, position: at)), type: .bool, position: at)
        let fitsThePath = pathCase.map { Expr(.comparison(.equal, read(entryCase, at), integer($0, at)), type: .bool, position: at) }
        let append = Expr(.builtin(.arrayAppend, [read(taken, at), read(entryCase, at)]), type: .void, position: at)
        return [
            .declare(taken, Expr(.arrayLiteral([]), type: .array(.int), position: at)),
            .forRange(row, lower: integer(0, at), upper: count, inclusive: false, body: [
                .declare(entryCase, Expr(.subscriptGet(read(collected, at), read(row, at)), type: .int, position: at)),
                .ifElse([.boolean(isNew)] + (fitsThePath.map { [.boolean($0)] } ?? []), then: [.expression(append)], otherwise: []),
            ], target: JumpTarget(), position: at),
        ]
    }

    func isAcceptedEntry(caseIndex: Variable, accepted: Expr, at: Int32) -> Expr {
        let isLink = Expr(.comparison(.equal, read(caseIndex, at), integer(linkEntryCase, at)), type: .bool, position: at)
        let hasDestination = Expr(.builtin(.arrayContains, [accepted, read(caseIndex, at)]), type: .bool, position: at)
        return Expr(.logicalOr(isLink, hasDestination), type: .bool, position: at)
    }

    func singleScreenContent(_ statements: CodeBlockItemListSyntax, owner: String, at: Int32) throws -> Expr {
        let roots = statements.filter { item in
            if case .decl = item.item { return false }
            return true
        }
        if roots.count > 1, let second = roots.dropFirst().first {
            throw failure(.unsupportedSyntax, at: position(of: second), item: "\(owner) with several root views", alternative: "wrap the views in a VStack")
        }
        return childrenList(try viewBuilderChildren(statements), at: at)
    }

    func navigationTitle(receiver: Expr, call: FunctionCallExprSyntax, name: String, at: Int32) throws -> Expr {
        guard call.trailingClosure == nil, call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "arguments of \(name)", alternative: "write .\(name)(\"Title\")")
        }
        if isBindingSyntax(argument.expression) {
            throw failure(.unsupportedMember, at: position(of: argument.expression), item: "\(name) with a binding, which makes an editable title", alternative: "pass a string or a Text")
        }
        if lexicalNavigationStacks == 0, isInsideRootView {
            throw failure(.unsupportedMember, at: at, item: "\(name) outside a NavigationStack", alternative: "wrap the screen in NavigationStack")
        }
        let title = try titleText(argument.expression, owner: name, at: position(of: argument.expression))
        let isSubtitle = name == "navigationSubtitle"
        return Expr(
            .view(api: navigationTitleAPI, arguments: [receiver, integer(isSubtitle ? 1 : 0, at), title]),
            type: .view,
            position: at
        )
    }

    func isTextValueSyntax(_ syntax: ExprSyntax) -> Bool {
        if syntax.is(FunctionCallExprSyntax.self), case .named(textValueType)? = valueRoot(of: syntax), isUnshadowedTypeName(textValueType) {
            return true
        }
        return probes {
            guard let view = try textValueView(syntax) else { throw ResolveAbort() }
            return view
        }
    }

    private func isBindingSyntax(_ syntax: ExprSyntax) -> Bool {
        if let reference = syntax.as(DeclReferenceExprSyntax.self) { return reference.baseName.text.hasPrefix("$") }
        var root = syntax
        while let next = spineChild(of: root) {
            root = next
        }
        return root.as(DeclReferenceExprSyntax.self)?.baseName.text.hasPrefix("$") == true
    }

    var isInsideRootView: Bool {
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if case .structure(let structure)? = current.selfVariable?.type, structure.name == "ContentView",
               structs["ContentView"] === structure {
                return current.name == "body"
            }
            function = current.parent
        }
        return false
    }

    func titleText(_ syntax: ExprSyntax, owner: String, at: Int32) throws -> Expr {
        if syntax.is(FunctionCallExprSyntax.self), case .named(textValueType)? = valueRoot(of: syntax), isUnshadowedTypeName(textValueType) {
            let text = try viewExpression(syntax)
            guard text.concreteType == textValueType else {
                throw failure(.typeMismatch, at: at, item: "\(owner) title \(self.text(of: syntax)), which is not a Text", alternative: "use only Text methods such as bold() on the title")
            }
            return text.expression
        }
        if let text = try textValueView(syntax) {
            return Expr(text.kind, type: .view, position: at)
        }
        let titleKinds: Set<ViewParameterKind> = [.localizedKey, .localizedResource, .string]
        let candidates = importedAPIs("Text.init").filter { api in
            guard api.isCallable, let first = api.parameters.first, first.label == nil, titleKinds.contains(first.kind) else { return false }
            return api.parameters.dropFirst().allSatisfy(\.hasDefault)
        }
        let value = ViewCallArgument(label: nil, syntax: syntax, value: try classify(syntax, hasLocalizedOverload: true, takesRange: false))
        let api = try select(candidates, [value], item: "\(owner) title", at: at)
        return try view(api, receiver: nil, [value], at: at)
    }

    func navigationLink(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if isInsideButton {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationLink inside a Button", alternative: "put the link beside the button")
        }
        if isInsideLinkLabel {
            throw failure(.unsupportedSyntax, at: at, item: "NavigationLink inside a NavigationLink's label", alternative: "put the links side by side")
        }
        let parts = try navigationLinkParts(call, at: at)
        let navigation = navigationEnvironment
        let label = try linkLabel(parts)
        let context = navigationLocal(.structure(navigation.context))
        let labelViews = navigationLocal(.array(.view))
        let built = navigationLocal(.view, isMutable: true)
        var outer: [Stmt] = [.declare(labelViews, label), .declare(context, read(navigation.current, at))]
        let contextField = { (field: NavigationContextField) in
            Expr(.field(self.read(context, at), field.rawValue), type: navigation.type(of: field), position: at)
        }
        let entry: Expr
        let entryCase: Int
        var inScope: [Stmt] = []
        let isSplitSidebarLink = isInsideSplitSidebarLinkList
        if isSplitSidebarLink {
            try rejectSidebarLinkInsideARow(call, at: at)
        }
        var selectedRow: Variable?
        var nativeLink: NativeLinkArguments?
        switch parts.target {
        case .destination(let destination):
            if innermostStackHasPath {
                throw failure(
                    .unsupportedSyntax,
                    at: at,
                    item: "NavigationLink with a destination in a NavigationStack(path:)",
                    alternative: "push with NavigationLink(value:) of the path's type, or append to the path"
                )
            }
            let id = navigationLocal(.int)
            let index = navigationLocal(.int)
            inScope.append(.declare(id, nextLinkIdentity(navigation, at: at)))
            inScope.append(.declare(index, Expr(.call(navigation.linkIndex, [contextField(.entries), read(id, at)]), type: .int, position: at)))
            let isActive = Expr(
                .logicalAnd(contextField(.isActive), Expr(.comparison(.greaterOrEqual, read(index, at), integer(0, at)), type: .bool, position: at)),
                type: .bool,
                position: at
            )
            if isSplitSidebarLink {
                let selected = navigationLocal(.bool)
                selectedRow = selected
                inScope.append(.declare(selected, Expr(.comparison(.greaterOrEqual, read(index, at), integer(0, at)), type: .bool, position: at)))
                let shown = try splitDetailDestination(navigation, destination: { try self.withinLazyContent(destination) }, at: at)
                inScope.append(.ifElse([.boolean(read(selected, at))], then: shown, otherwise: []))
            } else {
                let screen = try pushedScreen(navigation, context: context, index: index, at: at) {
                    self.lexicalNavigationStacks += 1
                    defer { self.lexicalNavigationStacks -= 1 }
                    return try self.withinLazyContent(destination)
                }
                inScope.append(.ifElse([.boolean(isActive)], then: screen, otherwise: []))
                let pushedSerial = Expr(.subscriptGet(contextField(.serials), read(index, at)), type: .int, position: at)
                nativeLink = NativeLinkArguments(
                    isPushed: isActive,
                    pushed: [pushedSerial, closingLink(navigation, context: context, id: id, at: at), read(id, at)],
                    resting: [integer(-1, at), nil, read(id, at)]
                )
            }
            entry = Expr(.enumCase(navigation.entry, linkEntryCase, [read(id, at)]), type: .enumeration(navigation.entry), position: at)
            entryCase = linkEntryCase
        case .value(let value):
            let caseIndex = try navigationEntryCase(for: value.type, at: value.position)
            let stored = navigationLocal(value.type)
            outer.append(.declare(stored, value))
            entry = Expr(.enumCase(navigation.entry, caseIndex, [read(stored, at)]), type: .enumeration(navigation.entry), position: at)
            entryCase = caseIndex
        }
        let entryValue = navigationLocal(.enumeration(navigation.entry))
        inScope.append(.declare(entryValue, entry))
        let push = navigationClosure(named: "navigationLink", parameters: [], capturing: [context, entryValue], at: at) { _ in
            [.expression(Expr(.closureCall(contextField(.push), [self.read(entryValue, at), self.integer(entryCase, at)]), type: .void, position: at))]
        }
        let linkArguments: [Expr?] = [read(labelViews, at), push, contextField(.isActive), read(listFlag, at), integer(entryCase, at)]
        let node = selectedRow.map { selected in
            Expr(.view(api: tagAPI, arguments: [read(labelViews, at), literal(true, at), read(selected, at), push, literal(true, at)]), type: .view, position: at)
        } ?? Expr(.view(api: navigationLinkAPI, arguments: linkArguments), type: .view, position: at)
        if selectedRow == nil, let nativeLink {
            let pushedNode = Expr(.view(api: navigationLinkAPI, arguments: linkArguments + nativeLink.pushed), type: .view, position: at)
            let restingNode = Expr(.view(api: navigationLinkAPI, arguments: linkArguments + nativeLink.resting), type: .view, position: at)
            inScope.append(whenDrawnNatively(
                [.ifElse([.boolean(nativeLink.isPushed)], then: [
                    .assign(target: read(built, at), value: pushedNode, position: at),
                ], otherwise: [
                    .assign(target: read(built, at), value: restingNode, position: at),
                ])],
                otherwise: [.assign(target: read(built, at), value: node, position: at)],
                at: at
            ))
        } else {
            inScope.append(.assign(target: read(built, at), value: node, position: at))
        }
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        let result = navigationLocal(.view, isMutable: true)
        outer.append(.assign(target: read(result, at), value: scoped, position: at))
        return Expr(.viewStatements(outer, result: result), type: .view, position: at)
    }

    private func closingLink(_ navigation: NavigationEnvironment, context: Variable, id: Variable, at: Int32) -> Expr {
        let contextField = { (field: NavigationContextField) in
            Expr(.field(self.read(context, at), field.rawValue), type: navigation.type(of: field), position: at)
        }
        return navigationClosure(named: "closeLink", parameters: [], capturing: [context, id], at: at) { _ in
            let index = self.navigationLocal(.int)
            let live = Expr(.closureCall(contextField(.liveEntries), []), type: navigation.entriesType, position: at)
            let isPushed = Expr(.comparison(.greaterOrEqual, self.read(index, at), self.integer(0, at)), type: .bool, position: at)
            return [
                .declare(index, Expr(.call(navigation.linkIndex, [live, self.read(id, at)]), type: .int, position: at)),
                .ifElse([.boolean(isPushed)], then: [
                    .expression(Expr(.closureCall(contextField(.truncate), [self.read(index, at)]), type: .void, position: at)),
                ], otherwise: []),
            ]
        }
    }

    private func linkLabel(_ parts: NavigationLinkParts) throws -> Expr {
        let wasInsideLinkLabel = isInsideLinkLabel
        isInsideLinkLabel = true
        defer { isInsideLinkLabel = wasInsideLinkLabel }
        return try parts.label()
    }

    func pushedScreen(
        _ navigation: NavigationEnvironment,
        context: Variable,
        index: Variable,
        serial givenSerial: Variable? = nil,
        presentedWith itemCounter: Variable? = nil,
        at: Int32,
        content: () throws -> Expr
    ) throws -> [Stmt] {
        let saved = navigationLocal(.structure(navigation.context))
        let views = navigationLocal(.array(.view))
        let contextField = { (field: NavigationContextField) in
            Expr(.field(self.read(context, at), field.rawValue), type: navigation.type(of: field), position: at)
        }
        let dismissCaptures = [context, index] + (givenSerial.map { [$0] } ?? [])
        let dismiss = navigationClosure(named: "dismiss", parameters: [], capturing: dismissCaptures, at: at) { _ in
            let truncate: Stmt = .expression(Expr(.closureCall(contextField(.truncate), [self.read(index, at)]), type: .void, position: at))
            let serial = givenSerial.map { self.read($0, at) } ?? Expr(.subscriptGet(contextField(.serials), self.read(index, at)), type: .int, position: at)
            return [self.whenDrawnNatively(
                self.dismissingNestedScreen(navigation, context: context, index: index, serial: serial, otherwise: truncate, at: at),
                otherwise: [truncate],
                at: at
            )]
        }
        let depth = Expr(.arithmetic(.add, read(index, at), integer(1, at)), type: .int, position: at)
        let live = { (field: NavigationContextField) in
            Expr(.closureCall(contextField(field), []), type: navigation.type(of: field == .liveEntries ? .entries : .serials), position: at)
        }
        let screenContext = Expr(
            .structInit(navigation.context, [
                literal(true, at),
                givenSerial == nil ? contextField(.entries) : live(.liveEntries),
                givenSerial == nil ? contextField(.serials) : live(.liveSerials),
                depth, contextField(.push), contextField(.truncate), dismiss,
                contextField(.present), contextField(.liveEntries), contextField(.liveSerials),
            ]),
            type: .structure(navigation.context),
            position: at
        )
        let serial = {
            givenSerial.map { self.read($0, at) } ?? Expr(.subscriptGet(contextField(.serials), self.read(index, at)), type: .int, position: at)
        }
        let screen = Expr(.view(api: navigationScreenAPI, arguments: [read(index, at), read(views, at), serial()]), type: .view, position: at)
        let nativeScreen = Expr(
            .view(api: navigationScreenAPI, arguments: [read(index, at), read(views, at), serial(), literal(givenSerial != nil, at), itemCounter.map { read($0, at) } ?? integer(0, at)]),
            type: .view,
            position: at
        )
        let flag = listFlag
        let savedFlag = navigationLocal(.bool)
        return [
            .compoundAssign(.add, target: read(navigation.screensThisRender, at), value: integer(1, at), position: at),
            navigationDepthTrap(beyond: read(navigation.screensThisRender, at), at: at),
            .expression(Expr(.builtin(.arrayAppend, [read(navigation.claimedSerials, at), serial()]), type: .void, position: at)),
            .declare(saved, read(navigation.current, at)),
            .declare(savedFlag, read(flag, at)),
            .assign(target: read(navigation.current, at), value: screenContext, position: at),
            .assign(target: read(flag, at), value: literal(false, at), position: at),
            .declare(views, try content()),
            .assign(target: read(flag, at), value: read(savedFlag, at), position: at),
            .assign(target: read(navigation.current, at), value: read(saved, at), position: at),
            whenDrawnNatively(
                [.expression(Expr(.builtin(.arrayAppend, [read(navigation.screens, at), nativeScreen]), type: .void, position: at))],
                otherwise: [.expression(Expr(.builtin(.arrayAppend, [read(navigation.screens, at), screen]), type: .void, position: at))],
                at: at
            ),
            .expression(Expr(.builtin(.arrayAppend, [read(navigation.screenSerials, at), serial()]), type: .void, position: at)),
        ]
    }

    private func dismissingNestedScreen(_ navigation: NavigationEnvironment, context: Variable, index: Variable, serial: Expr, otherwise truncate: Stmt, at: Int32) -> [Stmt] {
        let live = Expr(.closureCall(Expr(.field(read(context, at), NavigationContextField.liveEntries.rawValue), type: navigation.type(of: .liveEntries), position: at), []), type: navigation.entriesType, position: at)
        let first = navigationLocal(.int)
        let isPresentedBelow = Expr(.comparison(.greaterOrEqual, read(first, at), integer(0, at)), type: .bool, position: at)
        let isAtOrBelowTheScreen = Expr(.comparison(.lessOrEqual, read(first, at), read(index, at)), type: .bool, position: at)
        let request = Expr(.builtin(.library(.nativeNavigation), [serial]), type: .bool, position: at)
        return [
            .declare(first, Expr(.call(navigation.firstPresentedIndex, [live]), type: .int, position: at)),
            .ifElse([.boolean(isPresentedBelow), .boolean(isAtOrBelowTheScreen)], then: [.expression(request)], otherwise: [truncate]),
        ]
    }

    func navigationDestination(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let alternative = "write .navigationDestination(for: Item.self) { item in Detail(item: item) } and push with NavigationLink(value:)"
        if call.arguments.first.map({ ["isPresented", "item"].contains($0.label?.text ?? "") }) == true {
            return try presentationWithComputedBinding(call, at: at) {
                try stateDrivenDestination(receiver: receiver, call: call, at: at)
            }
        }
        var closure = call.trailingClosure
        var arguments = Array(call.arguments)
        if closure == nil, let last = arguments.last, last.label?.text == "destination", let written = last.expression.as(ClosureExprSyntax.self) {
            closure = written
            arguments.removeLast()
        }
        guard arguments.count == 1, let typeArgument = arguments.first, typeArgument.label?.text == "for", let closure,
              call.additionalTrailingClosures.isEmpty,
              let member = typeArgument.expression.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "self",
              let base = member.base, let type = try destinationType(base) else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of navigationDestination", alternative: alternative)
        }
        let parameterName: String
        if closure.signature == nil, shorthandParameterCount(closure) == 1 {
            parameterName = shorthandElement
        } else {
            guard let signature = closure.signature, case .simpleInput(let names)? = signature.parameterClause, names.count == 1,
                  signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
                  let name = names.first?.name else {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "navigationDestination content without one parameter", alternative: alternative)
            }
            parameterName = if case .identifier(let text) = name.tokenKind { text } else { "_" }
        }
        if lexicalNavigationStacks == 0, isInsideRootView {
            throw failure(.unsupportedMember, at: at, item: "navigationDestination outside a NavigationStack", alternative: "wrap the screen in NavigationStack")
        }
        let caseIndex = try navigationEntryCase(for: type, at: position(of: base))
        let navigation = navigationEnvironment
        let receiverView = navigationLocal(.view)
        let context = navigationLocal(.structure(navigation.context))
        let contextField = { (field: NavigationContextField) in
            Expr(.field(self.read(context, at), field.rawValue), type: navigation.type(of: field), position: at)
        }
        let index = navigationLocal(.int)
        let loop: Stmt = try withScope {
            let item = navigationLocal(solver.shallow(type))
            if closure.signature == nil { scope.shorthandClosure = closure.id }
            if parameterName != "_" {
                scope.variables[parameterName] = item
            }
            let screen = try pushedScreen(navigation, context: context, index: index, at: at) {
                self.lexicalNavigationStacks += 1
                defer { self.lexicalNavigationStacks -= 1 }
                return try self.singleScreenContent(closure.statements, owner: "navigationDestination", at: self.position(of: closure))
            }
            let unused = navigationLocal(.int, isMutable: true)
            let serial = Expr(.subscriptGet(contextField(.serials), read(index, at)), type: .int, position: at)
            let keyed = Expr(.keyedViewScope(key: serial, Expr(.viewStatements(screen, result: unused), type: .int, position: at)), type: .int, position: at)
            let element = Expr(.subscriptGet(contextField(.entries), read(index, at)), type: .enumeration(navigation.entry), position: at)
            let count = Expr(.builtin(.arrayCount, [contextField(.entries)]), type: .int, position: at)
            let isClaimed = Expr(.builtin(.arrayContains, [read(navigation.claimedSerials, at), serial]), type: .bool, position: at)
            let isUnclaimed = Expr(.logicalNot(isClaimed), type: .bool, position: at)
            return .forRange(
                index,
                lower: contextField(.depth),
                upper: count,
                inclusive: false,
                body: [.ifElse([.pattern(.enumCase(caseIndex, [.binding(item)]), element), .boolean(isUnclaimed)], then: [.expression(keyed)], otherwise: [])],
                target: JumpTarget(),
                position: at
            )
        }
        let built = navigationLocal(.view, isMutable: true)
        let registerCase = Expr(.builtin(.arrayAppend, [read(navigation.destinationCases, at), integer(caseIndex, at)]), type: .void, position: at)
        let inScope: [Stmt] = [
            .ifElse([.boolean(contextField(.isActive))], then: [.expression(registerCase), loop], otherwise: []),
            .assign(target: read(built, at), value: read(receiverView, at), position: at),
        ]
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        let result = navigationLocal(.view, isMutable: true)
        let outer: [Stmt] = [
            .declare(receiverView, receiver),
            .declare(context, read(navigation.current, at)),
            .assign(target: read(result, at), value: scoped, position: at),
        ]
        return Expr(.viewStatements(outer, result: result), type: .view, position: at)
    }

    private func destinationType(_ syntax: ExprSyntax) throws -> TypeRef? {
        if let named = try typeReference(syntax) { return named }
        guard let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
              ["Int", "String", "UUID"].contains(reference.baseName.text), isUnshadowedTypeName(reference.baseName.text) else {
            return nil
        }
        return try resolveType(TypeSyntax(IdentifierTypeSyntax(name: reference.baseName)))
    }

    func insideList(_ list: Expr, at: Int32) -> Expr {
        guard case .view(let api, let arguments) = list.kind else { return list }
        let flag = listFlag
        let saved = navigationLocal(.bool)
        var statements: [Stmt] = [
            .declare(saved, read(flag, at)),
            .assign(target: read(flag, at), value: literal(true, at), position: at),
        ]
        let held = arguments.map { argument -> Expr? in
            guard let argument else { return nil }
            let local = navigationLocal(argument.type)
            statements.append(.declare(local, argument))
            return read(local, at)
        }
        let result = navigationLocal(.view, isMutable: true)
        statements.append(.assign(target: read(flag, at), value: read(saved, at), position: at))
        statements.append(.assign(target: read(result, at), value: Expr(.view(api: api, arguments: held), type: .view, position: at), position: at))
        return Expr(.viewStatements(statements, result: result), type: .view, position: at)
    }

    var listFlag: Variable {
        if let navigationListFlag { return navigationListFlag }
        let flag = Variable(name: "navigation.insideList", isMutable: true, type: .bool, owner: main)
        flag.isGlobal = true
        flag.isFileScope = true
        navigationListFlag = flag
        return flag
    }

    func nextLinkIdentity(_ navigation: NavigationEnvironment, at: Int32) -> Expr {
        let next = navigationLocal(.int, isMutable: true)
        let counter = read(navigation.linkCounter, at)
        let initial = Expr(
            .viewStatements([
                .compoundAssign(.add, target: counter, value: integer(1, at), position: at),
                .assign(target: read(next, at), value: read(navigation.linkCounter, at), position: at),
            ], result: next),
            type: .int,
            position: at
        )
        let slot = Expr(.stateSlot(index: 0, defaultValue: initial), type: .stateBox(.int), position: at)
        return Expr(.stateValue(slot), type: .int, position: at)
    }

    func navigationValue(_ syntax: ExprSyntax) throws -> Expr {
        let firstVariable = solver.variableCount
        let value = try expression(syntax)
        if solver.isLiteralVariable(value.type) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        return value
    }

    func navigationEntryCase(for type: TypeRef, at: Int32) throws -> Int {
        let navigation = navigationEnvironment
        let resolved = solver.shallow(type)
        if solver.isPoisoned(resolved) { throw ResolveAbort() }
        guard isNavigationValue(resolved) else {
            throw failure(
                .unsupportedType,
                at: at,
                item: "navigation value of type \(solver.describe(resolved))",
                alternative: "push a Hashable struct, an enum, an Int, a String or a UUID"
            )
        }
        if let known = navigation.valueCases[resolved] { return known }
        let index = navigation.entry.cases.count
        navigation.entry.cases.append(EnumCaseDecl(name: "value\(index)", index: index, payload: [EnumPayloadField(label: nil, type: resolved)]))
        navigation.valueCases[resolved] = index
        return index
    }

    private func isNavigationValue(_ type: TypeRef) -> Bool {
        switch type {
        case .int, .string, .uuid:
            return true
        case .enumeration(let enumeration):
            return !enumeration.hasPayloads || equatableDeclarations[ObjectIdentifier(enumeration)]?.requiresHashable == true
        case .structure(let structure):
            return equatableDeclarations[ObjectIdentifier(structure)]?.requiresHashable == true
        default:
            return false
        }
    }

    func navigationLocal(_ type: TypeRef, isMutable: Bool = false) -> Variable {
        Variable(name: "", isMutable: isMutable, type: type, owner: currentFunction)
    }

    func navigationClosure(
        named name: String,
        parameters: [TypeRef],
        result: TypeRef = .void,
        capturing captured: [Variable],
        at: Int32,
        body: ([Variable]) -> [Stmt]
    ) -> Expr {
        let function = FunctionDecl(name: name, position: at)
        function.parent = currentFunction
        function.result = result
        let variables = parameters.map { Variable(name: "", isMutable: false, type: $0, owner: function) }
        function.parameters = variables.map { Parameter(label: nil, variable: $0, defaultValue: nil) }
        for variable in captured {
            variable.isCaptured = true
        }
        function.captures = captured
        function.body = body(variables)
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func read(_ variable: Variable, _ at: Int32) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    private func integer(_ value: Int, _ at: Int32) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    private func literal(_ value: Bool, _ at: Int32) -> Expr {
        Expr(.boolLiteral(value), type: .bool, position: at)
    }
}

enum NavigationLinkTarget {
    case destination(() throws -> Expr)
    case value(Expr)
}

struct NavigationLinkParts {
    let label: () throws -> Expr
    let target: NavigationLinkTarget
}

extension Resolver {
    func navigationLinkParts(_ call: FunctionCallExprSyntax, at: Int32) throws -> NavigationLinkParts {
        var arguments = call.arguments.map { (label: $0.label?.text, syntax: $0.expression) }
        if let trailing = call.trailingClosure {
            arguments.append((label: nil, syntax: ExprSyntax(trailing)))
        }
        for extra in call.additionalTrailingClosures {
            arguments.append((label: extra.label.text, syntax: ExprSyntax(extra.closure)))
        }
        let labels = arguments.map { $0.label }
        let alternative = "write NavigationLink(\"Title\") { Destination() }, NavigationLink { Destination() } label: { Label() } or NavigationLink(value: item) { Label() }"
        if let deprecated = arguments.first(where: { ["isActive", "tag", "selection"].contains($0.label ?? "") }) {
            throw failure(.unsupportedMember, at: position(of: deprecated.syntax), item: "NavigationLink(\(deprecated.label ?? ""):), which SwiftUI deprecates", alternative: alternative)
        }
        func closureViews(_ syntax: ExprSyntax, owner: String) throws -> Expr {
            guard let closure = syntax.as(ClosureExprSyntax.self), closure.signature == nil else {
                throw failure(.unsupportedSyntax, at: position(of: syntax), item: "\(owner) of NavigationLink", alternative: alternative)
            }
            return try singleScreenContent(closure.statements, owner: "NavigationLink \(owner)", at: position(of: syntax))
        }
        func viewArgument(_ syntax: ExprSyntax) throws -> Expr {
            childrenList([try viewExpression(syntax).expression], at: position(of: syntax))
        }
        let trailingCount = (call.trailingClosure == nil ? 0 : 1) + call.additionalTrailingClosures.count
        let firstIsTrailing = call.arguments.isEmpty && call.trailingClosure != nil
        let lastIsTrailing = call.trailingClosure != nil && call.arguments.count == labels.count - trailingCount
        func linkTitle(_ title: ExprSyntax) throws -> Expr {
            if isTextValueSyntax(title) {
                throw failure(.unsupportedSyntax, at: position(of: title), item: "NavigationLink with a Text title", alternative: "pass a string, or write NavigationLink { Destination() } label: { Text(...) }")
            }
            return childrenList([try titleText(title, owner: "NavigationLink", at: position(of: title))], at: at)
        }
        switch labels.count {
        case 2 where labels == [nil, nil] && call.arguments.count == 1 && lastIsTrailing:
            let title = arguments[0].syntax
            let destination = arguments[1].syntax
            return NavigationLinkParts(
                label: { try linkTitle(title) },
                target: .destination { try closureViews(destination, owner: "destination") }
            )
        case 2 where labels == [nil, "destination"] && call.trailingClosure == nil:
            let title = arguments[0].syntax
            let destination = arguments[1].syntax
            guard destination.is(ClosureExprSyntax.self) else {
                throw failure(.unsupportedMember, at: position(of: destination), item: "NavigationLink(_:destination:) with a view, which SwiftUI deprecates", alternative: "pass a closure, as in NavigationLink(\"Title\", destination: { Detail() })")
            }
            return NavigationLinkParts(
                label: { try linkTitle(title) },
                target: .destination { try closureViews(destination, owner: "destination") }
            )
        case 2 where labels == [nil, "label"] && firstIsTrailing, 2 where labels == ["destination", "label"] || labels == ["destination", nil] && lastIsTrailing:
            let destination = arguments[0].syntax
            let label = arguments[1].syntax
            let isClosure = destination.is(ClosureExprSyntax.self)
            return NavigationLinkParts(
                label: { try closureViews(label, owner: "label") },
                target: .destination { isClosure ? try closureViews(destination, owner: "destination") : try viewArgument(destination) }
            )
        case 2 where labels == ["value", nil] && lastIsTrailing, 2 where labels == ["value", "label"]:
            let value = try navigationValue(arguments[0].syntax)
            let label = arguments[1].syntax
            return NavigationLinkParts(label: { try closureViews(label, owner: "label") }, target: .value(value))
        case 2 where labels == [nil, "value"]:
            let title = arguments[0].syntax
            let value = try navigationValue(arguments[1].syntax)
            return NavigationLinkParts(label: { try linkTitle(title) }, target: .value(value))
        default:
            throw failure(.unsupportedSyntax, at: at, item: "NavigationLink arguments", alternative: alternative)
        }
    }
}

private let environmentWrapper = "Environment"
private let supportedEnvironmentKeys = "\\.dismiss"

extension Resolver {
    func isEnvironmentDeclaration(_ node: VariableDeclSyntax) -> Bool {
        guard importsSwiftUI, node.attributes.count == 1, case .attribute(let attribute)? = node.attributes.first,
              attribute.attributeName.as(IdentifierTypeSyntax.self)?.name.text == environmentWrapper else {
            return false
        }
        return nominalType(named: environmentWrapper) == nil
    }

    func resolveEnvironmentProperty(_ node: VariableDeclSyntax, in structure: StructDecl) {
        let at = position(of: node)
        guard viewStructs[ObjectIdentifier(structure)] != nil else {
            report(.unsupportedSyntax, at: at, item: "@Environment outside a view")
            return
        }
        guard node.bindingSpecifier.tokenKind == .keyword(.var), node.bindings.count == 1, let binding = node.bindings.first,
              binding.accessorBlock == nil, binding.initializer == nil, let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
            report(.unsupportedSyntax, at: at, item: "@Environment needs a single var without a value")
            return
        }
        if case .attribute(let attribute)? = node.attributes.first, case .argumentList(let arguments)? = attribute.arguments,
           arguments.count == 1, let argument = arguments.first, argument.label == nil, isTypeSelf(argument.expression) {
            environmentObjectProperty(node, binding: binding, name: identifier.identifier.text, type: argument.expression, in: structure)
            return
        }
        guard case .attribute(let attribute)? = node.attributes.first, case .argumentList(let arguments)? = attribute.arguments,
              arguments.count == 1, let argument = arguments.first, argument.label == nil,
              let path = argument.expression.as(KeyPathExprSyntax.self), path.root == nil, path.components.count == 1,
              let component = path.components.first?.component.as(KeyPathPropertyComponentSyntax.self),
              component.declName.argumentNames == nil else {
            report(
                .unsupportedSyntax,
                at: at,
                item: "@Environment with \(text(of: node.attributes))",
                alternative: "the engine reads only \(supportedEnvironmentKeys), as in @Environment(\\.dismiss) private var dismiss"
            )
            return
        }
        let key = component.declName.baseName.text
        guard key == "dismiss" else {
            report(
                .unsupportedMember,
                at: position(of: argument.expression),
                item: "environment value \\.\(key)",
                alternative: key == "openURL"
                    ? "show a Link(\"Title\", destination: url), whose tap the host receives"
                    : "the engine reads only \(supportedEnvironmentKeys) so far"
            )
            return
        }
        if let annotation = binding.typeAnnotation, text(of: annotation.type) != "DismissAction" {
            report(.typeMismatch, at: position(of: annotation.type), item: "\\.dismiss read as \(text(of: annotation.type))", alternative: "write DismissAction or leave the type out")
            return
        }
        let name = identifier.identifier.text
        if structure.fields.contains(where: { $0.name == name || $0.name == "_\(name)" }) {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let navigation = navigationEnvironment
        let field = StructField(name: name, isMutable: false, type: .structure(navigation.dismissAction), hasDefault: true)
        field.isPrivate = node.modifiers.contains { $0.name.text == "private" }
        let current = Expr(.variable(navigation.current), type: navigation.current.type, position: at)
        let action = Expr(.field(current, NavigationContextField.dismiss.rawValue), type: navigation.type(of: .dismiss), position: at)
        field.defaultValue = Expr(.structInit(navigation.dismissAction, [action]), type: field.type, position: at)
        structure.fields.append(field)
    }

    func environmentActionCall(_ callee: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard let navigation, case .structure(let structure) = solver.shallow(callee.type), structure === navigation.dismissAction else {
            return nil
        }
        guard callArguments.items.isEmpty else {
            throw failure(.wrongArguments, at: at, item: "dismiss takes no arguments", alternative: "write dismiss()")
        }
        let action = Expr(.field(callee, 0), type: navigation.dismissAction.fields[0].type, position: at)
        return Expr(.closureCall(action, []), type: .void, position: at)
    }
}

let toolbarAPI = -23
let toolbarItemAPI = -24
let maximumToolbarItems = 12

enum ToolbarSide: Int {
    case trailing
    case leading
    case center
}

let toolbarPlacementNames = [
    "automatic", "primaryAction", "secondaryAction", "confirmationAction", "destructiveAction", "navigation",
    "cancellationAction", "principal", "status", "topBarLeading", "topBarTrailing", "bottomBar", "keyboard",
]

private let toolbarPlacements: [String: ToolbarSide] = [
    "automatic": .trailing,
    "primaryAction": .trailing,
    "secondaryAction": .trailing,
    "confirmationAction": .trailing,
    "destructiveAction": .trailing,
    "navigation": .leading,
    "cancellationAction": .leading,
    "principal": .center,
    "status": .center,
    "topBarLeading": .leading,
    "topBarTrailing": .trailing,
    "bottomBar": .trailing,
    "keyboard": .trailing,
]

private let iOSToolbarPlacements: Set<String> = ["topBarLeading", "topBarTrailing", "bottomBar", "keyboard"]

private let unsupportedToolbarPlacements: [String: String] = [
    "navigationBarLeading": "use .topBarLeading, which replaced it",
    "navigationBarTrailing": "use .topBarTrailing, which replaced it",
    "bottomOrnament": "use .bottomBar",
]

private let toolbarAlternative = "write .toolbar { ToolbarItem(placement: .primaryAction) { Button(\"Add\") { } } }"

extension Resolver {
    func toolbar(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        var closure = call.trailingClosure
        var arguments = Array(call.arguments)
        if closure == nil, let last = arguments.last, last.label?.text == "content", let written = last.expression.as(ClosureExprSyntax.self) {
            closure = written
            arguments.removeLast()
        }
        guard arguments.isEmpty, call.additionalTrailingClosures.isEmpty, let closure, closure.signature == nil else {
            let item = arguments.first.map { "toolbar(\(text(of: $0.expression)), ...)" } ?? "arguments of toolbar"
            throw failure(.unsupportedMember, at: at, item: item, alternative: toolbarAlternative)
        }
        if lexicalNavigationStacks == 0, isInsideRootView {
            throw failure(.unsupportedMember, at: at, item: "toolbar outside a NavigationStack", alternative: "wrap the screen in NavigationStack")
        }
        var items: [Expr] = []
        var isViewBuilder: Bool?
        for statement in closure.statements {
            guard case .expr(let expression) = statement.item, !expression.is(IfExprSyntax.self), !expression.is(SwitchExprSyntax.self) else {
                throw failure(.unsupportedSyntax, at: position(of: statement), item: "statement in a toolbar", alternative: "put each item in ToolbarItem, and conditions inside its content")
            }
            let isItem = isToolbarItemCall(expression)
            if let isViewBuilder, isViewBuilder == isItem {
                throw failure(
                    .typeMismatch,
                    at: position(of: statement),
                    item: "toolbar that mixes views with ToolbarItem",
                    alternative: "wrap each view in ToolbarItem, or write only views"
                )
            }
            isViewBuilder = !isItem
            items.append(try toolbarItem(expression))
            if items.count > maximumToolbarItems {
                throw failure(.unsupportedSyntax, at: position(of: statement), item: "more than \(maximumToolbarItems) toolbar items", alternative: "group actions in a Menu")
            }
        }
        let list = outsideList(Expr(.arrayLiteral(items), type: .array(.view), position: at), at: at)
        return Expr(.view(api: toolbarAPI, arguments: [receiver, list]), type: .view, position: at)
    }

    private func isToolbarItemCall(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) else {
            return false
        }
        return callee.baseName.text.hasPrefix("Toolbar") && isUnshadowedTypeName(callee.baseName.text)
    }

    private func toolbarItem(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
              ["ToolbarItem", "ToolbarItemGroup"].contains(callee.baseName.text), isUnshadowedTypeName(callee.baseName.text) else {
            if let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
               callee.baseName.text.hasPrefix("Toolbar"), isUnshadowedTypeName(callee.baseName.text) {
                throw failure(.unsupportedType, at: at, item: "toolbar content \(callee.baseName.text)", alternative: toolbarAlternative)
            }
            let view = try viewExpression(syntax).expression
            return toolbarItemNode("automatic", [view], at: at)
        }
        let owner = callee.baseName.text
        var placement = "automatic"
        for argument in call.arguments {
            guard argument.label?.text == "placement" else {
                throw failure(.unsupportedMember, at: position(of: argument), item: "\(owner)(\(argument.label?.text ?? "_"):)", alternative: toolbarAlternative)
            }
            placement = try toolbarPlacement(argument.expression)
        }
        guard let content = call.trailingClosure, content.signature == nil, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) without a content closure", alternative: toolbarAlternative)
        }
        let children = try viewBuilderChildren(content.statements)
        return toolbarItemNode(placement, children, at: at)
    }

    private func toolbarItemNode(_ placement: String, _ children: [Expr], at: Int32) -> Expr {
        let side = toolbarPlacements[placement] ?? .trailing
        let sideCode = Expr(.integerLiteral(side.rawValue, Double(side.rawValue)), type: .int, position: at)
        let code = toolbarPlacementNames.firstIndex(of: placement) ?? 0
        let placementCode = Expr(.integerLiteral(code, Double(code)), type: .int, position: at)
        return Expr(.view(api: toolbarItemAPI, arguments: [sideCode, childrenList(children, at: at), placementCode]), type: .view, position: at)
    }

    private func toolbarPlacement(_ syntax: ExprSyntax) throws -> String {
        let at = position(of: syntax)
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base == nil || member.base.map({ text(of: $0) }) == "ToolbarItemPlacement" else {
            throw failure(.unsupportedSyntax, at: at, item: "toolbar placement \(text(of: syntax))", alternative: "write a placement such as .primaryAction")
        }
        let name = member.declName.baseName.text
        if iOSToolbarPlacements.contains(name), platform == .macOS {
            throw unavailableOnPlatform("toolbar placement .\(name)", alternative: "use .primaryAction or .automatic", at: at)
        }
        if let alternative = unsupportedToolbarPlacements[name] {
            throw failure(.unsupportedMember, at: at, item: "toolbar placement .\(name)", alternative: alternative)
        }
        guard toolbarPlacements[name] != nil else {
            let names = toolbarPlacementNames.filter { platform == .iOS || !iOSToolbarPlacements.contains($0) }.map { ".\($0)" }.joined(separator: ", ")
            throw failure(.unsupportedMember, at: at, item: "toolbar placement .\(name)", alternative: "use one of \(names)")
        }
        return name
    }
}

let tabViewAPI = -26
let tabAPI = -27

private let tabAlternative = "write TabView { Tab(\"Home\", systemImage: \"house\") { Home() } } or give each view .tabItem { Label(\"Home\", systemImage: \"house\") }"

private struct TabArgument {
    let label: String?
    let syntax: ExprSyntax
}

extension Resolver {
    func tabView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard let content = call.trailingClosure, content.signature == nil, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "TabView without a content closure", alternative: tabAlternative)
        }
        var selection: Expr?
        for argument in call.arguments {
            guard argument.label?.text == "selection" else {
                throw failure(.unsupportedMember, at: position(of: argument), item: "TabView(\(argument.label?.text ?? "_"):)", alternative: tabAlternative)
            }
            selection = try tabSelection(argument.expression)
        }
        if let selection, let valueType = selectionValueType(selection), !usesTabValues(content.statements) || ![.int, .string].contains(valueType) {
            return try taggedTabView(content, selection: selection, valueType: valueType, at: at)
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let items = content.statements.filter { item in
            if case .decl = item.item { return false }
            return true
        }
        let usesTabs = items.contains { isTabCall($0) }
        if usesTabs {
            guard let notTab = items.first(where: { !isTabCall($0) }) else {
                let valueType = selection.flatMap { selectionValueType($0) }
                let tabs = try items.map { item -> Expr in
                    guard case .expr(let expression) = item.item else { throw ResolveAbort() }
                    return try tab(expression, valueType: valueType, requiresValue: selection != nil)
                }
                return tabViewNode(kind: 0, children: tabs, selection: selection, at: at)
            }
            throw failure(.typeMismatch, at: position(of: notTab), item: "TabView that mixes Tab with views", alternative: tabAlternative)
        }
        return tabViewNode(kind: 1, children: try viewBuilderChildren(content.statements), selection: nil, at: at)
    }

    private func tabViewNode(kind: Int, children: [Expr], selection: Expr?, at: Int32) -> Expr {
        let kindValue = Expr(.integerLiteral(kind, Double(kind)), type: .int, position: at)
        return Expr(.view(api: tabViewAPI, arguments: [kindValue, childrenList(children, at: at), selection]), type: .view, position: at)
    }

    private func tabSelection(_ syntax: ExprSyntax) throws -> Expr {
        let binding = try expression(syntax)
        guard case .stateBox(let value) = solver.shallow(binding.type), isSelectionValue(value) else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            if case .stateBox(let value) = solver.shallow(binding.type), solver.isPoisoned(value) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: syntax),
                item: "TabView selection \(text(of: syntax))",
                alternative: "select tabs with a binding to \(selectionValueTypes)"
            )
        }
        return binding
    }

    private func usesTabValues(_ statements: CodeBlockItemListSyntax) -> Bool {
        statements.contains { isTabCall($0) }
    }

    private func taggedTabView(_ content: ClosureExprSyntax, selection: Expr, valueType: TypeRef, at: Int32) throws -> Expr {
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let items = content.statements.filter { item in
            if case .decl = item.item { return false }
            return true
        }
        let tagged = selectionFlag(true, at)
        guard items.contains(where: { isTabCall($0) }) else {
            return try selectionContainer(binding: selection, valueType: valueType, at: at) { _ in
                let children = childrenList(try viewBuilderChildren(content.statements), at: at)
                let kind = Expr(.integerLiteral(1, 1), type: .int, position: at)
                return Expr(.view(api: tabViewAPI, arguments: [kind, children, nil, tagged]), type: .view, position: at)
            }
        }
        if let notTab = items.first(where: { !isTabCall($0) }) {
            throw failure(.typeMismatch, at: position(of: notTab), item: "TabView that mixes Tab with views", alternative: tabAlternative)
        }
        return try selectionContainer(binding: selection, valueType: valueType, at: at) { _ in
            let context = selectionContext(for: valueType)
            let contextLocal = selectionLocal(context.variable.type)
            var statements: [Stmt] = [.declare(contextLocal, selectionRead(context.variable, at))]
            var tabs: [Expr] = []
            for item in items {
                guard case .expr(let expression) = item.item else { throw ResolveAbort() }
                let built = try tab(expression, valueType: valueType, requiresValue: true)
                guard case .view(let api, var arguments) = built.kind, arguments.count == 6, let value = arguments[4] else { throw ResolveAbort() }
                let valueLocal = selectionLocal(valueType)
                statements.append(.declare(valueLocal, value))
                let values = Expr(.field(selectionRead(contextLocal, at), SelectionContextField.values.rawValue), type: context.type(of: .values), position: at)
                let isSelected = Expr(.builtin(.arrayContains, [values, selectionRead(valueLocal, at)]), type: .bool, position: at)
                let choose = selectionClosure(named: "chooseTab", parameters: [], capturing: [contextLocal, valueLocal], at: at) { _ in
                    let select = Expr(.field(self.selectionRead(contextLocal, at), SelectionContextField.select.rawValue), type: context.type(of: .select), position: at)
                    return [.expression(Expr(.closureCall(select, [self.selectionRead(valueLocal, at)]), type: .void, position: at))]
                }
                arguments[4] = nil
                arguments += [isSelected, choose]
                tabs.append(Expr(.view(api: api, arguments: arguments), type: .view, position: built.position))
            }
            let kind = Expr(.integerLiteral(0, 0), type: .int, position: at)
            let node = Expr(.view(api: tabViewAPI, arguments: [kind, childrenList(tabs, at: at), nil, tagged]), type: .view, position: at)
            let result = selectionLocal(.view, isMutable: true)
            statements.append(.assign(target: selectionRead(result, at), value: node, position: at))
            return Expr(.viewStatements(statements, result: result), type: .view, position: at)
        }
    }

    func selectionValueType(_ selection: Expr) -> TypeRef? {
        guard case .stateBox(let value) = solver.shallow(selection.type) else { return nil }
        return solver.shallow(value)
    }

    private func isTabCall(_ item: CodeBlockItemSyntax) -> Bool {
        guard case .expr(let expression) = item.item else { return false }
        var current = expression
        while let call = current.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
            current = base
        }
        guard let call = current.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) else { return false }
        return callee.baseName.text == "Tab" && isUnshadowedTypeName("Tab")
    }

    private func tab(_ syntax: ExprSyntax, valueType: TypeRef?, requiresValue: Bool) throws -> Expr {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self) else { throw ResolveAbort() }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
            guard member.declName.baseName.text == "badge", call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
                  call.trailingClosure == nil else {
                throw failure(.unsupportedMember, at: at, item: "Tab modifier \(member.declName.baseName.text)", alternative: "the engine supports .badge(_:) with an Int on a Tab")
            }
            let inner = try tab(base, valueType: valueType, requiresValue: requiresValue)
            let badge = try coerce(try expression(argument.expression, expected: .int), to: .int, syntax: argument.expression)
            if let number = literalNumber(badge), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: position(of: argument.expression), item: "view number \(text(of: argument.expression)) is beyond the limit of 1e9")
            }
            guard case .view(let api, var arguments) = inner.kind else { return inner }
            arguments[5] = badge
            return Expr(.view(api: api, arguments: arguments), type: .view, position: at)
        }
        var arguments = call.arguments.map { TabArgument(label: $0.label?.text, syntax: $0.expression) }
        guard let content = call.trailingClosure, content.signature == nil, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "Tab without a content closure", alternative: tabAlternative)
        }
        guard arguments.count >= 2, arguments[0].label == nil, arguments[1].label == "systemImage" else {
            throw failure(.unsupportedSyntax, at: at, item: "Tab arguments", alternative: "write Tab(\"Home\", systemImage: \"house\") { Home() }")
        }
        let title = arguments.removeFirst().syntax
        let image = try coerce(try expression(arguments.removeFirst().syntax, expected: .string), to: .string, syntax: call)
        var value: Expr?
        if let next = arguments.first, next.label == "value" {
            arguments.removeFirst()
            guard let valueType else {
                throw failure(.unsupportedMember, at: position(of: next.syntax), item: "Tab(value:) in a TabView without selection", alternative: "add TabView(selection: $selection)")
            }
            value = try coerce(try expression(next.syntax, expected: valueType), to: valueType, syntax: next.syntax)
        }
        if let extra = arguments.first {
            throw failure(.unsupportedMember, at: position(of: extra.syntax), item: "Tab(\(extra.label ?? "_"):)", alternative: "write Tab(\"Home\", systemImage: \"house\", value: 0) { Home() }")
        }
        if requiresValue, value == nil {
            throw failure(.unsupportedSyntax, at: at, item: "Tab without value: in a TabView with selection", alternative: "give each tab a value, as in Tab(\"Home\", systemImage: \"house\", value: 0)")
        }
        let titleText = try self.titleText(title, owner: "Tab", at: position(of: title))
        guard case .view(let textAPI, let textArguments) = titleText.kind, let titleValue = textArguments.first ?? nil,
              let selected = importedAPIs("Text.init").first(where: { $0.id == textAPI }) else {
            throw failure(.unsupportedSyntax, at: position(of: title), item: "Tab title \(text(of: title))", alternative: "pass a string literal or a String")
        }
        let isKey = selected.parameters.first?.kind == .localizedKey
        let views = try singleScreenContent(content.statements, owner: "Tab", at: position(of: content))
        let keyFlag = Expr(.integerLiteral(isKey ? 1 : 0, isKey ? 1 : 0), type: .int, position: at)
        return Expr(.view(api: tabAPI, arguments: [keyFlag, titleValue, image, views, value, nil]), type: .view, position: at)
    }
}

let searchableAPI = -25

private let searchAlternative = "write .searchable(text: $query) or .searchable(text: $query, prompt: \"Search\")"

extension Resolver {
    func searchable(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty, let first = call.arguments.first, first.label?.text == "text" else {
            throw failure(.unsupportedMember, at: at, item: "arguments of searchable", alternative: searchAlternative)
        }
        var prompt: Expr?
        for argument in call.arguments.dropFirst() {
            guard argument.label?.text == "prompt", prompt == nil else {
                throw failure(.unsupportedMember, at: position(of: argument), item: "searchable(\(argument.label?.text ?? "_"):)", alternative: searchAlternative)
            }
            prompt = try titleText(argument.expression, owner: "searchable prompt", at: position(of: argument.expression))
        }
        if lexicalNavigationStacks == 0, isInsideRootView {
            throw failure(.unsupportedMember, at: at, item: "searchable outside a NavigationStack", alternative: "wrap the screen in NavigationStack")
        }
        let binding = try expression(first.expression)
        guard case .stateBox(let value) = solver.shallow(binding.type), solver.shallow(value) == .string else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: position(of: first.expression), item: "searchable text \(text(of: first.expression))", alternative: "pass a binding to a String, as in $query")
        }
        return Expr(.view(api: searchableAPI, arguments: [receiver, binding, prompt]), type: .view, position: at)
    }
}

private struct NativeLinkArguments {
    let isPushed: Expr
    let pushed: [Expr?]
    let resting: [Expr?]
}
