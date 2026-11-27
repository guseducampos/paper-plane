import EngineDiagnostics
import EngineIR
import SwiftSyntax

let presentationAPI = -31
let presentationLayerAPI = -32
let presentationRootAPI = -33

enum PresentationKind: Int {
    case sheet
    case alert
    case confirmationDialog
    case popover
    case fullScreenCover
}

enum PresentationLayerField: Int {
    case kind
    case level
    case content
    case close
    case title
    case message
    case actions
    case hasCancel
    case showsTitle
}

final class PresentationEnvironment {
    let layers: Variable
    let keys: Variable
    let level: Variable
    let claimed: Variable
    let counter: Variable
    let owners: Variable
    let ownerChecks: Variable
    let claims: Variable
    let claimChecks: Variable
    let refused: Variable

    static var checkType: TypeRef { .function(parameters: [], result: .bool) }

    init(main: FunctionDecl) {
        layers = Variable(name: "presentation.layers", isMutable: true, type: .array(.view), owner: main)
        keys = Variable(name: "presentation.keys", isMutable: true, type: .array(.int), owner: main)
        level = Variable(name: "presentation.level", isMutable: true, type: .int, owner: main)
        claimed = Variable(name: "presentation.claimed", isMutable: true, type: .int, owner: main)
        counter = Variable(name: "presentation.counter", isMutable: true, type: .int, owner: main)
        owners = Variable(name: "presentation.owners", isMutable: true, type: .array(.int), owner: main)
        ownerChecks = Variable(name: "presentation.ownerChecks", isMutable: true, type: .array(Self.checkType), owner: main)
        claims = Variable(name: "presentation.claims", isMutable: true, type: .array(.int), owner: main)
        claimChecks = Variable(name: "presentation.claimChecks", isMutable: true, type: .array(Self.checkType), owner: main)
        refused = Variable(name: "presentation.refused", isMutable: true, type: .bool, owner: main)
        for variable in [layers, keys, level, claimed, counter, owners, ownerChecks, claims, claimChecks, refused] {
            variable.isGlobal = true
            variable.isFileScope = true
        }
    }
}

private struct PresentationRequest {
    let kind: PresentationKind
    let binding: Expr
    let isItem: Bool
    let itemName: String?
    let presenting: ExprSyntax?
    let onDismiss: ExprSyntax?
    let title: ExprSyntax?
    let showsTitle: Bool
    let content: ClosureExprSyntax?
    let message: ClosureExprSyntax?
}

private let sheetAlternative = "write .sheet(isPresented: $isShowing) { Content() } or .sheet(item: $selected) { item in Detail(item: item) }"
private let alertAlternative = "write .alert(\"Title\", isPresented: $isShowing) { Button(\"OK\") { } } message: { Text(\"Details\") }"
private let dialogAlternative = "write .confirmationDialog(\"Title\", isPresented: $isShowing) { Button(\"Delete\", role: .destructive) { } }"
private let fullScreenCoverAlternative = "write .fullScreenCover(isPresented: $isShowing) { Content() } or .fullScreenCover(item: $selected) { item in Detail(item: item) }"
private let popoverAlternative = "write .popover(isPresented: $isShowing) { Content() }, which the engine draws as a card inside the program's bounds"

let maximumPresentationNesting = 12

let presentationModifierNames: Set<String> = ["sheet", "alert", "confirmationDialog", "popover", "fullScreenCover"]

extension Resolver {
    var presentationEnvironment: PresentationEnvironment {
        if let presentation { return presentation }
        let made = PresentationEnvironment(main: main)
        presentation = made
        return made
    }

    func finishPresentations(rootView: FunctionDecl?, eachPass: [Stmt]) {
        guard let presentation, let rootView, case .returnValue(let body?, let at)? = rootView.body.first else { return }
        let content = Variable(name: "", isMutable: true, type: .view, owner: rootView)
        let row = Variable(name: "", isMutable: false, type: .int, owner: rootView)
        let layers = Expr(.variable(presentation.layers), type: .array(.view), position: at)
        let keys = Expr(.variable(presentation.keys), type: .array(.int), position: at)
        let count = Expr(.builtin(.arrayCount, [layers]), type: .int, position: at)
        let rows = Expr(
            .forEachViews(
                element: row,
                source: .range(lower: selectionInteger(0, at), upper: count, inclusive: false),
                id: Expr(.subscriptGet(keys, Expr(.variable(row), type: .int, position: at)), type: .int, position: at),
                idKind: engineRowIdentity,
                body: [Expr(.subscriptGet(layers, Expr(.variable(row), type: .int, position: at)), type: .view, position: at)]
            ),
            type: .view,
            position: at
        )
        let empty = { (type: TypeRef) in Expr(.arrayLiteral([]), type: type, position: at) }
        let checksType = TypeRef.array(PresentationEnvironment.checkType)
        let global = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: at) }
        let node = Expr(
            .view(api: presentationRootAPI, arguments: [Expr(.variable(content), type: .view, position: at), Expr(.arrayLiteral([rows]), type: .array(.view), position: at)]),
            type: .view,
            position: at
        )
        let isSecondPass = Variable(name: "", isMutable: true, type: .bool, owner: rootView)
        let buildsAgain = Variable(name: "", isMutable: true, type: .bool, owner: rootView)
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: at) }
        let ownersChanged = Expr(.comparison(.notEqual, global(presentation.owners), global(presentation.claims)), type: .bool, position: at)
        let refusedWhileAnOwnerLeft = Expr(
            .logicalAnd(
                Expr(.logicalAnd(Expr(.logicalNot(read(isSecondPass)), type: .bool, position: at), global(presentation.refused)), type: .bool, position: at),
                ownersChanged
            ),
            type: .bool,
            position: at
        )
        let adoptClaims: [Stmt] = [
            .assign(target: global(presentation.owners), value: global(presentation.claims), position: at),
            .assign(target: global(presentation.ownerChecks), value: global(presentation.claimChecks), position: at),
        ]
        let pass: [Stmt] = eachPass + [
            .assign(target: layers, value: empty(.array(.view)), position: at),
            .assign(target: keys, value: empty(.array(.int)), position: at),
            .assign(target: Expr(.variable(presentation.level), type: .int, position: at), value: selectionInteger(0, at), position: at),
            .assign(target: Expr(.variable(presentation.claimed), type: .int, position: at), value: selectionInteger(0, at), position: at),
            .assign(target: global(presentation.claims), value: empty(.array(.int)), position: at),
            .assign(target: global(presentation.claimChecks), value: empty(checksType), position: at),
            .assign(target: global(presentation.refused), value: selectionFlag(false, at), position: at),
            .assign(target: read(content), value: body, position: at),
            .assign(target: read(buildsAgain), value: refusedWhileAnOwnerLeft, position: at),
            .assign(target: read(isSecondPass), value: selectionFlag(true, at), position: at),
        ] + adoptClaims
        rootView.body = [
            .declare(content, Expr(.view(api: presentationLayerAPI, arguments: []), type: .view, position: at)),
            .declare(isSecondPass, selectionFlag(false, at)),
            .declare(buildsAgain, selectionFlag(false, at)),
            .repeatWhile(body: pass, condition: read(buildsAgain), target: JumpTarget()),
            .returnValue(node, position: at),
        ]
        main.body = [
            .declare(presentation.layers, empty(.array(.view))),
            .declare(presentation.keys, empty(.array(.int))),
            .declare(presentation.level, selectionInteger(0, at)),
            .declare(presentation.claimed, selectionInteger(0, at)),
            .declare(presentation.counter, selectionInteger(0, at)),
            .declare(presentation.owners, empty(.array(.int))),
            .declare(presentation.ownerChecks, empty(checksType)),
            .declare(presentation.claims, empty(.array(.int))),
            .declare(presentation.claimChecks, empty(checksType)),
            .declare(presentation.refused, selectionFlag(false, at)),
        ] + main.body
    }

    func presentationModifier(receiver: Expr, call: FunctionCallExprSyntax, name: String, at: Int32) throws -> Expr {
        let request: PresentationRequest
        switch name {
        case "sheet": request = try sheetRequest(call, kind: .sheet, alternative: sheetAlternative, at: at)
        case "popover": request = try sheetRequest(call, kind: .popover, alternative: popoverAlternative, at: at)
        case "fullScreenCover":
            guard platform == .iOS else {
                throw unavailableOnPlatform("view modifier fullScreenCover", alternative: "use .sheet, which the engine draws inside the program's bounds", at: at)
            }
            request = try sheetRequest(call, kind: .fullScreenCover, alternative: fullScreenCoverAlternative, at: at)
        case "alert": request = try alertRequest(call, kind: .alert, alternative: alertAlternative, at: at)
        default: request = try alertRequest(call, kind: .confirmationDialog, alternative: dialogAlternative, at: at)
        }
        return try presentation(receiver: receiver, request: request, at: at)
    }

    private func trailingClosures(_ call: FunctionCallExprSyntax) -> (arguments: [(label: String?, syntax: ExprSyntax)], closures: [(label: String?, closure: ClosureExprSyntax)]) {
        var arguments = call.arguments.map { (label: $0.label?.text, syntax: $0.expression) }
        var closures: [(label: String?, closure: ClosureExprSyntax)] = []
        while let last = arguments.last, let closure = last.syntax.as(ClosureExprSyntax.self), ["content", "actions", "message"].contains(last.label ?? "") {
            closures.insert((last.label, closure), at: 0)
            arguments.removeLast()
        }
        if let trailing = call.trailingClosure {
            closures.append((nil, trailing))
        }
        for extra in call.additionalTrailingClosures {
            closures.append((extra.label.text, extra.closure))
        }
        return (arguments, closures)
    }

    private func sheetRequest(_ call: FunctionCallExprSyntax, kind: PresentationKind, alternative: String, at: Int32) throws -> PresentationRequest {
        let owner = kind == .sheet ? "sheet" : kind == .fullScreenCover ? "fullScreenCover" : "popover"
        let (arguments, closures) = trailingClosures(call)
        var bindingSyntax: ExprSyntax?
        var isItem = false
        var onDismiss: ExprSyntax?
        for argument in arguments {
            switch argument.label {
            case "isPresented"? where bindingSyntax == nil && onDismiss == nil:
                bindingSyntax = argument.syntax
            case "item"? where bindingSyntax == nil && onDismiss == nil:
                bindingSyntax = argument.syntax
                isItem = true
            case "onDismiss"? where (kind == .sheet || kind == .fullScreenCover) && onDismiss == nil && bindingSyntax != nil:
                onDismiss = argument.syntax
            default:
                throw failure(.unsupportedMember, at: position(of: argument.syntax), item: "\(owner)(\(argument.label ?? "_"):)", alternative: alternative)
            }
        }
        guard let bindingSyntax, closures.count == 1, let content = closures.first?.closure, closures.first?.label == nil || closures.first?.label == "content" else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of \(owner)", alternative: alternative)
        }
        let itemName = try closureParameter(content, required: isItem, owner: owner, alternative: alternative)
        let binding = try presentationBinding(bindingSyntax, isItem: isItem, owner: owner, alternative: alternative)
        return PresentationRequest(
            kind: kind, binding: binding, isItem: isItem, itemName: itemName, presenting: nil, onDismiss: onDismiss,
            title: nil, showsTitle: false, content: content, message: nil
        )
    }

    private func alertRequest(_ call: FunctionCallExprSyntax, kind: PresentationKind, alternative: String, at: Int32) throws -> PresentationRequest {
        let owner = kind == .alert ? "alert" : "confirmationDialog"
        let (arguments, closures) = trailingClosures(call)
        if let first = arguments.first, first.label == "isPresented" {
            if kind == .alert, arguments.contains(where: { $0.label == "error" }) {
                throw failure(
                    .unsupportedMember,
                    at: position(of: first.syntax),
                    item: "alert(isPresented:error:), which needs a LocalizedError the engine does not have yet",
                    alternative: "keep the message in a String? and write .alert(\"Title\", isPresented: $isShowing, presenting: message) { _ in Button(\"OK\") { } } message: { Text($0) }"
                )
            }
            throw failure(
                .unsupportedMember,
                at: position(of: first.syntax),
                item: "\(owner)(isPresented:content:) with an \(kind == .alert ? "Alert" : "ActionSheet") value, which SwiftUI deprecates",
                alternative: alternative
            )
        }
        var title: ExprSyntax?
        var bindingSyntax: ExprSyntax?
        var presenting: ExprSyntax?
        var showsTitle = true
        var rank = 0
        for (index, argument) in arguments.enumerated() {
            let argumentRank = alertArgumentRank(argument.label, index: index)
            guard argumentRank > rank else {
                throw failure(.unsupportedMember, at: position(of: argument.syntax), item: "\(owner)(\(argument.label ?? "_"):) out of order", alternative: alternative)
            }
            rank = argumentRank
            switch argument.label {
            case nil where index == 0:
                title = argument.syntax
            case "isPresented"? where bindingSyntax == nil:
                bindingSyntax = argument.syntax
            case "presenting"? where presenting == nil:
                presenting = argument.syntax
            case "titleVisibility"? where kind == .confirmationDialog:
                showsTitle = try titleVisibility(argument.syntax)
            default:
                throw failure(.unsupportedMember, at: position(of: argument.syntax), item: "\(owner)(\(argument.label ?? "_"):)", alternative: alternative)
            }
        }
        guard let title, let bindingSyntax else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of \(owner)", alternative: alternative)
        }
        var actions: ClosureExprSyntax?
        var message: ClosureExprSyntax?
        for (index, closure) in closures.enumerated() {
            switch closure.label {
            case nil where index == 0, "actions"? where actions == nil:
                actions = closure.closure
            case "message"? where message == nil:
                message = closure.closure
            default:
                throw failure(.unsupportedMember, at: position(of: closure.closure), item: "\(owner)(\(closure.label ?? "_"):)", alternative: alternative)
            }
        }
        guard let actions else {
            throw failure(.unsupportedSyntax, at: at, item: "\(owner) without actions", alternative: alternative)
        }
        try checkDialogActions(actions.statements, owner: owner, allowsForEach: true)
        if let message {
            try checkDialogMessage(message.statements, owner: owner)
        }
        let itemName = try closureParameter(actions, required: presenting != nil, owner: owner, alternative: alternative)
        if let message {
            _ = try closureParameter(message, required: presenting != nil, owner: owner, alternative: alternative)
        }
        let binding = try presentationBinding(bindingSyntax, isItem: false, owner: owner, alternative: alternative)
        return PresentationRequest(
            kind: kind, binding: binding, isItem: false, itemName: itemName, presenting: presenting, onDismiss: nil,
            title: title, showsTitle: showsTitle, content: actions, message: message
        )
    }

    private func alertArgumentRank(_ label: String?, index: Int) -> Int {
        switch label {
        case nil: index == 0 ? 1 : 0
        case "isPresented"?: 2
        case "titleVisibility"?: 3
        case "presenting"?: 4
        default: 5
        }
    }

    private func checkDialogActions(_ statements: CodeBlockItemListSyntax, owner: String, allowsForEach: Bool) throws {
        let alternative = "write only Button and TextField views directly in the actions, or a ForEach of buttons, as SwiftUI shows nothing else there"
        for item in statements {
            guard case .expr(let expression) = item.item else {
                throw failure(.unsupportedSyntax, at: position(of: item), item: "\(owner) action \(text(of: item))", alternative: alternative)
            }
            if allowsForEach, let call = expression.as(FunctionCallExprSyntax.self), call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "ForEach",
               let content = call.trailingClosure {
                try checkDialogActions(content.statements, owner: owner, allowsForEach: false)
                if hasCancelButton(content.statements) {
                    throw failure(.unsupportedSyntax, at: position(of: content), item: "\(owner) cancel button inside ForEach", alternative: "put the Button(role: .cancel) beside the ForEach")
                }
                continue
            }
            guard case .named(let name)? = valueRoot(of: expression), ["Button", "TextField"].contains(name), isUnshadowedTypeName(name) else {
                throw failure(.unsupportedSyntax, at: position(of: expression), item: "\(owner) action \(text(of: expression))", alternative: alternative)
            }
        }
    }

    private func checkDialogMessage(_ statements: CodeBlockItemListSyntax, owner: String) throws {
        for item in statements {
            guard case .expr(let expression) = item.item, case .named(textValueType)? = valueRoot(of: expression), isUnshadowedTypeName(textValueType) else {
                throw failure(.unsupportedSyntax, at: position(of: item), item: "\(owner) message \(text(of: item))", alternative: "write a Text in the message, as SwiftUI shows nothing else there")
            }
        }
    }

    private func titleVisibility(_ syntax: ExprSyntax) throws -> Bool {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base == nil || member.base.map({ text(of: $0) }) == "Visibility" else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "titleVisibility \(text(of: syntax))", alternative: "write .automatic, .visible or .hidden")
        }
        switch member.declName.baseName.text {
        case "automatic", "visible": return true
        case "hidden": return false
        default: throw failure(.unsupportedMember, at: position(of: syntax), item: "titleVisibility .\(member.declName.baseName.text)", alternative: "write .automatic, .visible or .hidden")
        }
    }

    private func closureParameter(_ closure: ClosureExprSyntax, required: Bool, owner: String, alternative: String) throws -> String? {
        guard let signature = closure.signature else {
            if required {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) content without a parameter for the presented value", alternative: alternative)
            }
            return nil
        }
        guard required, signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, let name = names.first?.name else {
            throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) content signature \(text(of: signature))", alternative: alternative)
        }
        switch name.tokenKind {
        case .identifier(let text): return text
        case .wildcard: return "_"
        default: throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) parameter \(text(of: name))", alternative: alternative)
        }
    }

    private func presentationBinding(_ syntax: ExprSyntax, isItem: Bool, owner: String, alternative: String) throws -> Expr {
        let binding = isItem ? try expression(syntax) : try expression(syntax, expected: .stateBox(.bool))
        let type = solver.shallow(binding.type)
        if solver.isPoisoned(type) { throw ResolveAbort() }
        guard case .stateBox(let value) = type else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(owner) binding \(text(of: syntax))", alternative: alternative)
        }
        if solver.isPoisoned(value) { throw ResolveAbort() }
        if isItem {
            guard case .optional(let wrapped) = solver.shallow(value), identifiableValueType(wrapped) else {
                throw failure(
                    .unsupportedType,
                    at: position(of: syntax),
                    item: "\(owner)(item:) of type \(solver.describe(value))",
                    alternative: "bind an optional Identifiable value whose id is \(supportedIdentityTypes)"
                )
            }
        } else if solver.shallow(value) != .bool {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(owner)(isPresented:) of type \(solver.describe(value))", alternative: "bind a Bool, as in $isShowing")
        }
        return binding
    }

    private func identifiableValueType(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure(let structure): identifiableStructs[ObjectIdentifier(structure)] != nil
        case .enumeration(let enumeration): identifiableEnums[ObjectIdentifier(enumeration)] != nil
        default: false
        }
    }

    private func presentation(receiver: Expr, request: PresentationRequest, at: Int32) throws -> Expr {
        let computedCommit = activeComputedCommit
        activeComputedCommit = nil
        activeComputedRead = nil
        let environment = presentationEnvironment
        let navigation = navigationEnvironment
        guard case .stateBox(let boundType) = solver.shallow(request.binding.type) else { throw ResolveAbort() }
        let receiverLocal = selectionLocal(.view)
        let bindingLocal = selectionLocal(request.binding.type)
        internalBindingLocals.insert(ObjectIdentifier(bindingLocal))
        var outer: [Stmt] = [.declare(receiverLocal, receiver), .declare(bindingLocal, request.binding)]
        var presentedData: Variable?
        if let presenting = request.presenting {
            let data = try navigationValue(presenting)
            let local = selectionLocal(data.type)
            outer.append(.declare(local, data))
            presentedData = local
        }
        var onDismissLocal: Variable?
        if let onDismiss = request.onDismiss {
            let action = try expression(onDismiss, expected: .function(parameters: [], result: .void))
            let local = selectionLocal(action.type)
            outer.append(.declare(local, action))
            onDismissLocal = local
        }
        let current = Expr(.bindingValue(selectionRead(bindingLocal, at)), type: boundType, position: at)
        func presentedTest() -> Expr {
            let value = Expr(.bindingValue(selectionRead(bindingLocal, at)), type: boundType, position: at)
            var test: Expr = request.isItem ? Expr(.isNil(value, negated: true), type: .bool, position: at) : value
            if let presentedData, case .optional = solver.shallow(presentedData.type) {
                let hasData = Expr(.isNil(selectionRead(presentedData, at), negated: true), type: .bool, position: at)
                test = Expr(.logicalAnd(test, hasData), type: .bool, position: at)
            }
            return test
        }
        let shown = selectionLocal(.bool)
        let key = selectionLocal(.int)
        let isFree = presentationLevelIsFree(environment, key: key, at: at)
        let check = selectionClosure(named: "isStillPresented", parameters: [], result: .bool, capturing: [bindingLocal] + (presentedData.map { [$0] } ?? []), at: at) { _ in
            [.returnValue(presentedTest(), position: at)]
        }
        let close = selectionClosure(named: "closePresentation", parameters: [], capturing: [bindingLocal] + (computedCommit.map { [$0] } ?? []), at: at) { _ in
            let target = Expr(.bindingValue(self.selectionRead(bindingLocal, at)), type: boundType, position: at)
            let closed = request.isItem ? Expr(.nilLiteral, type: boundType, position: at) : self.selectionFlag(false, at)
            let commit = computedCommit.map { commit -> Stmt in
                .expression(Expr(.closureCall(self.selectionRead(commit, at), []), type: .void, position: at))
            }
            return [.assign(target: target, value: closed, position: at)] + (commit.map { [$0] } ?? [])
        }
        let closeLocal = selectionLocal(close.type)
        let wanted = selectionLocal(.bool)
        let refusal = Expr(.logicalAnd(selectionRead(wanted, at), Expr(.logicalNot(selectionRead(shown, at)), type: .bool, position: at)), type: .bool, position: at)
        let refused = Expr(.variable(environment.refused), type: .bool, position: at)
        var inScope: [Stmt] = [
            .declare(key, presentationKey(environment, at: at)),
            .declare(wanted, presentedTest()),
            .declare(shown, Expr(.logicalAnd(selectionRead(wanted, at), isFree), type: .bool, position: at)),
            .ifElse([.boolean(refusal)], then: [.assign(target: refused, value: selectionFlag(true, at), position: at)], otherwise: []),
            .declare(closeLocal, close),
        ]
        let presented = try presentedLayer(request, environment: environment, navigation: navigation, binding: bindingLocal, boundType: boundType,
                                           data: presentedData, close: closeLocal, key: key, check: check, at: at)
        inScope.append(.ifElse([.boolean(selectionRead(shown, at))], then: presented, otherwise: []))
        var keyInt: Expr?
        var keyString: Expr?
        if request.isItem, case .optional(let wrapped) = solver.shallow(boundType) {
            let item = selectionLocal(wrapped)
            let keyValue = try presentedItemKey(of: item, at: at)
            let keyType = solver.shallow(keyValue.type)
            let unwrapped = selectionLocal(.optional(keyType), isMutable: true)
            inScope.append(.declare(unwrapped, Expr(.nilLiteral, type: .optional(keyType), position: at)))
            inScope.append(.ifElse(
                [.optionalBinding(item, current)],
                then: [.assign(target: selectionRead(unwrapped, at), value: Expr(.optionalWrap(keyValue), type: .optional(keyType), position: at), position: at)],
                otherwise: []
            ))
            let fallback = keyType == .int ? selectionInteger(0, at) : Expr(.stringLiteral(""), type: .string, position: at)
            let read = Expr(.nilCoalesce(selectionRead(unwrapped, at), fallback), type: keyType, position: at)
            if keyType == .int { keyInt = read } else { keyString = read }
        }
        let onDismissRead = onDismissLocal.map { selectionRead($0, at) }
        let node = Expr(
            .view(api: presentationAPI, arguments: [
                selectionRead(receiverLocal, at), selectionRead(shown, at), onDismissRead, keyInt, keyString, selectionRead(key, at),
                selectionInteger(request.kind.rawValue, at),
            ]),
            type: .view,
            position: at
        )
        let built = selectionLocal(.view, isMutable: true)
        inScope.append(.assign(target: selectionRead(built, at), value: node, position: at))
        nextViewSite += 1
        let scoped = Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(inScope, result: built), type: .view, position: at)), type: .view, position: at)
        let result = selectionLocal(.view, isMutable: true)
        outer.append(.assign(target: selectionRead(result, at), value: scoped, position: at))
        return Expr(.viewStatements(outer, result: result), type: .view, position: at)
    }

    private func presentationLevelIsFree(_ environment: PresentationEnvironment, key: Variable, at: Int32) -> Expr {
        let level = { Expr(.variable(environment.level), type: .int, position: at) }
        let claimed = Expr(.variable(environment.claimed), type: .int, position: at)
        let owners = { Expr(.variable(environment.owners), type: environment.owners.type, position: at) }
        let checks = Expr(.variable(environment.ownerChecks), type: environment.ownerChecks.type, position: at)
        let unclaimedBefore = Expr(.comparison(.greaterOrEqual, level(), Expr(.builtin(.arrayCount, [owners()]), type: .int, position: at)), type: .bool, position: at)
        let owner = Expr(.subscriptGet(owners(), level()), type: .int, position: at)
        let ownedByThis = Expr(.comparison(.equal, owner, selectionRead(key, at)), type: .bool, position: at)
        let ownerCheck = Expr(.subscriptGet(checks, level()), type: PresentationEnvironment.checkType, position: at)
        let ownerStillPresents = Expr(.closureCall(ownerCheck, []), type: .bool, position: at)
        let ownerLeft = Expr(.logicalNot(ownerStillPresents), type: .bool, position: at)
        let available = Expr(.logicalOr(Expr(.logicalOr(unclaimedBefore, ownedByThis), type: .bool, position: at), ownerLeft), type: .bool, position: at)
        let firstAtThisLevel = Expr(.comparison(.equal, claimed, level()), type: .bool, position: at)
        return Expr(.logicalAnd(firstAtThisLevel, available), type: .bool, position: at)
    }

    private func presentationKey(_ environment: PresentationEnvironment, at: Int32) -> Expr {
        let next = selectionLocal(.int, isMutable: true)
        let counter = Expr(.variable(environment.counter), type: .int, position: at)
        let initial = Expr(
            .viewStatements([
                .compoundAssign(.add, target: counter, value: selectionInteger(1, at), position: at),
                .assign(target: selectionRead(next, at), value: Expr(.variable(environment.counter), type: .int, position: at), position: at),
            ], result: next),
            type: .int,
            position: at
        )
        let slot = Expr(.stateSlot(index: 0, defaultValue: initial), type: .stateBox(.int), position: at)
        return Expr(.stateValue(slot), type: .int, position: at)
    }

    private func presentedItemKey(of item: Variable, at: Int32) throws -> Expr {
        guard let id = try identifiableID(of: selectionRead(item, at), at: at) else { throw ResolveAbort() }
        return id
    }

    private func presentedLayer(
        _ request: PresentationRequest,
        environment: PresentationEnvironment,
        navigation: NavigationEnvironment,
        binding: Variable,
        boundType: TypeRef,
        data: Variable?,
        close: Variable,
        key: Variable,
        check: Expr,
        at: Int32
    ) throws -> [Stmt] {
        let level = { Expr(.variable(environment.level), type: .int, position: at) }
        let index = selectionLocal(.int)
        let ownLevel = selectionLocal(.int)
        let savedContext = selectionLocal(.structure(navigation.context))
        let ignorePush = selectionClosure(named: "ignorePush", parameters: [.enumeration(navigation.entry), .int], capturing: [], at: at) { _ in [] }
        let ignoreTruncate = selectionClosure(named: "ignoreTruncate", parameters: [.int], capturing: [], at: at) { _ in [] }
        let presentedContext = Expr(
            .structInit(navigation.context, [
                selectionFlag(false, at),
                Expr(.arrayLiteral([]), type: navigation.entriesType, position: at),
                Expr(.arrayLiteral([]), type: .array(.int), position: at),
                selectionInteger(0, at),
                ignorePush,
                ignoreTruncate,
                selectionRead(close, at),
                stoppingPresent(navigation, at: at),
                ignoringLiveEntries(navigation, at: at),
                ignoringLiveSerials(at: at),
            ]),
            type: .structure(navigation.context),
            position: at
        )
        let layers = { Expr(.variable(environment.layers), type: .array(.view), position: at) }
        let keys = { Expr(.variable(environment.keys), type: .array(.int), position: at) }
        let placeholder = Expr(.view(api: presentationLayerAPI, arguments: []), type: .view, position: at)
        let isTooDeep = Expr(.comparison(.greaterOrEqual, level(), selectionInteger(maximumPresentationNesting, at)), type: .bool, position: at)
        var statements: [Stmt] = [
            .expression(Expr(.builtin(.trapIfContainersNestTooDeeply, [isTooDeep]), type: .void, position: at)),
            .assign(target: Expr(.variable(environment.claimed), type: .int, position: at), value: Expr(.arithmetic(.add, level(), selectionInteger(1, at)), type: .int, position: at), position: at),
            .declare(index, Expr(.builtin(.arrayCount, [layers()]), type: .int, position: at)),
            .declare(ownLevel, level()),
            .expression(Expr(.builtin(.arrayAppend, [layers(), placeholder]), type: .void, position: at)),
            .expression(Expr(.builtin(.arrayAppend, [keys(), selectionRead(key, at)]), type: .void, position: at)),
            .expression(Expr(.builtin(.arrayAppend, [Expr(.variable(environment.claims), type: environment.claims.type, position: at), selectionRead(key, at)]), type: .void, position: at)),
            .expression(Expr(.builtin(.arrayAppend, [Expr(.variable(environment.claimChecks), type: environment.claimChecks.type, position: at), check]), type: .void, position: at)),
            .declare(savedContext, Expr(.variable(navigation.current), type: navigation.current.type, position: at)),
            .assign(target: Expr(.variable(navigation.current), type: navigation.current.type, position: at), value: presentedContext, position: at),
            .compoundAssign(.add, target: level(), value: selectionInteger(1, at), position: at),
        ]
        let content = selectionLocal(.array(.view), isMutable: true)
        let message = selectionLocal(.array(.view), isMutable: true)
        statements.append(.declare(content, Expr(.arrayLiteral([]), type: .array(.view), position: at)))
        statements.append(.declare(message, Expr(.arrayLiteral([]), type: .array(.view), position: at)))
        let built = try withPresentedContent {
            try presentedViews(request, binding: binding, boundType: boundType, data: data, content: content, message: message, at: at)
        }
        let flag = listFlag
        let savedFlag = selectionLocal(.bool)
        statements.append(.declare(savedFlag, selectionRead(flag, at)))
        statements.append(.assign(target: selectionRead(flag, at), value: selectionFlag(false, at), position: at))
        statements += built
        statements.append(.assign(target: selectionRead(flag, at), value: selectionRead(savedFlag, at), position: at))
        let title: Expr
        if let titleSyntax = request.title {
            title = childrenList([try titleText(titleSyntax, owner: request.kind == .alert ? "alert" : "confirmationDialog", at: position(of: titleSyntax))], at: at)
        } else {
            title = Expr(.arrayLiteral([]), type: .array(.view), position: at)
        }
        let hasCancel = request.content.map { hasCancelButton($0.statements) } ?? false
        let isSheet = request.kind == .sheet || request.kind == .popover || request.kind == .fullScreenCover
        let layer = Expr(
            .view(api: presentationLayerAPI, arguments: [
                selectionInteger(request.kind.rawValue, at),
                selectionRead(ownLevel, at),
                isSheet ? selectionRead(content, at) : Expr(.arrayLiteral([]), type: .array(.view), position: at),
                selectionRead(close, at),
                title,
                selectionRead(message, at),
                isSheet ? Expr(.arrayLiteral([]), type: .array(.view), position: at) : selectionRead(content, at),
                selectionFlag(hasCancel, at),
                selectionFlag(request.showsTitle, at),
            ]),
            type: .view,
            position: at
        )
        statements += [
            .compoundAssign(.subtract, target: level(), value: selectionInteger(1, at), position: at),
            .assign(target: Expr(.variable(navigation.current), type: navigation.current.type, position: at), value: selectionRead(savedContext, at), position: at),
            .assign(target: Expr(.subscriptGet(layers(), selectionRead(index, at)), type: .view, position: at), value: layer, position: at),
        ]
        return statements
    }

    private func withPresentedContent<T>(_ body: () throws -> T) rethrows -> T {
        let wasInsideButton = isInsideButton
        let wasInsideLinkLabel = isInsideLinkLabel
        let stacks = lexicalNavigationStacks
        let wasPathStack = innermostStackHasPath
        let column = splitColumnContext
        isInsideButton = false
        isInsideLinkLabel = false
        lexicalNavigationStacks = 0
        innermostStackHasPath = false
        splitColumnContext = nil
        defer {
            isInsideButton = wasInsideButton
            isInsideLinkLabel = wasInsideLinkLabel
            lexicalNavigationStacks = stacks
            innermostStackHasPath = wasPathStack
            splitColumnContext = column
        }
        return try body()
    }

    private func presentedViews(
        _ request: PresentationRequest,
        binding: Variable,
        boundType: TypeRef,
        data: Variable?,
        content: Variable,
        message: Variable,
        at: Int32
    ) throws -> [Stmt] {
        guard let closure = request.content else { throw ResolveAbort() }
        if request.isItem, case .optional(let wrapped) = solver.shallow(boundType) {
            return try withScope {
                let item = selectionLocal(wrapped)
                if let name = request.itemName, name != "_" {
                    scope.variables[name] = item
                }
                let id = try presentedItemKey(of: item, at: at)
                let row = selectionLocal(.int)
                let views = try viewBuilderChildren(closure.statements)
                let keyed = Expr(
                    .forEachViews(element: row, source: .range(lower: selectionInteger(0, at), upper: selectionInteger(1, at), inclusive: false), id: id, idKind: engineRowIdentity, body: views),
                    type: .view,
                    position: at
                )
                let current = Expr(.bindingValue(selectionRead(binding, at)), type: boundType, position: at)
                return [.ifElse(
                    [.optionalBinding(item, current)],
                    then: [.assign(target: selectionRead(content, at), value: Expr(.arrayLiteral([keyed]), type: .array(.view), position: at), position: at)],
                    otherwise: []
                )]
            }
        }
        guard let data, request.itemName != nil else {
            var statements: [Stmt] = [.assign(target: selectionRead(content, at), value: childrenList(try viewBuilderChildren(closure.statements), at: at), position: at)]
            if let messageClosure = request.message {
                statements.append(.assign(target: selectionRead(message, at), value: childrenList(try viewBuilderChildren(messageClosure.statements), at: at), position: at))
            }
            return statements
        }
        let dataType = solver.shallow(data.type)
        let valueType: TypeRef
        if case .optional(let wrapped) = dataType { valueType = wrapped } else { valueType = dataType }
        return try withScope {
            let value = selectionLocal(valueType)
            if let name = request.itemName, name != "_" {
                scope.variables[name] = value
            }
            var body: [Stmt] = [.assign(target: selectionRead(content, at), value: childrenList(try viewBuilderChildren(closure.statements), at: at), position: at)]
            if let messageClosure = request.message {
                body.append(try withScope {
                    if let name = messageClosure.signature.flatMap({ messageParameter($0) }), name != "_" {
                        scope.variables[name] = value
                    }
                    return .assign(target: selectionRead(message, at), value: childrenList(try viewBuilderChildren(messageClosure.statements), at: at), position: at)
                })
            }
            if case .optional = dataType {
                return [.ifElse([.optionalBinding(value, selectionRead(data, at))], then: body, otherwise: [])]
            }
            return [.declare(value, selectionRead(data, at))] + body
        }
    }

    private func messageParameter(_ signature: ClosureSignatureSyntax) -> String? {
        guard case .simpleInput(let names)? = signature.parameterClause, let name = names.first?.name else { return nil }
        switch name.tokenKind {
        case .identifier(let text): return text
        default: return nil
        }
    }

    private func hasCancelButton(_ statements: CodeBlockItemListSyntax) -> Bool {
        statements.contains { item in
            guard case .expr(let expression) = item.item, let call = expression.as(FunctionCallExprSyntax.self),
                  call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Button" else {
                return false
            }
            return call.arguments.contains { argument in
                argument.label?.text == "role" && ["cancel", ".cancel", "ButtonRole.cancel"].contains(text(of: argument.expression))
            }
        }
    }
}
