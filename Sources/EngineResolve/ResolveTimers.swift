import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let timerPublisherTypeName = "Publishers.Autoconnect<Timer.TimerPublisher>"
let timerFormAlternative = "declare let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect() in ContentView and add .onReceive(timer) { date in ... } to the outermost view of its body, or tick with .task { while !Task.isCancelled { try? await Task.sleep(for: .seconds(1)); ... } }"
private let taskLoopAlternative = "tick with .task { while !Task.isCancelled { try? await Task.sleep(for: .seconds(1)); ... } }, which SwiftUI cancels when the view leaves"
let combineAlternative = "leave it out; SwiftUI brings Timer.publish and onReceive, the only Combine publisher the engine runs, and other work fits .onChange(of:), .task or an @Observable model"
let publisherAlternative = "use .onChange(of:) to react to a value, .task for work over time, or a method of an @Observable model; the engine runs .onReceive only with a Timer.publish property of ContentView"
private let timerUseAlternative = "use the timer only in .onReceive(timer) { date in ... }, and stop it with timer.upstream.connect().cancel()"
private let rootContainerNames: Set<String> = ["VStack", "HStack", "ZStack", "Group"]
private let modifiersKeepingSubscriptions: Set<String> = [
    "padding", "frame", "opacity", "background", "font", "foregroundStyle", "foregroundColor", "cornerRadius", "shadow", "overlay",
    "clipShape", "tint", "lineLimit", "multilineTextAlignment", "disabled", "help", "accessibilityLabel", "navigationTitle", "toolbar",
    "onAppear", "onDisappear", "onChange", "onTapGesture", "task", "sheet", "alert", "onReceive",
]
private let cancellingActionNames: Set<String> = [
    "onReceive", "onAppear", "onDisappear", "onChange", "onTapGesture", "onLongPressGesture", "onSubmit", "task", "Button",
]

private enum ReceiverPlace {
    case outermost
    case nested
    case followedBy(String)
}

struct TimerProperty {
    let key: Int
    let interval: Double
    let field: StructField
}

private struct TimerChain {
    let publish: FunctionCallExprSyntax
    let autoconnect: FunctionCallExprSyntax?
}

extension Resolver {
    var timerPublisherDeclaration: StructDecl {
        if let timerPublisherStorage { return timerPublisherStorage }
        let declaration = StructDecl(name: timerPublisherTypeName)
        declaration.fields = [StructField(name: " key", isMutable: false, type: .int, hasDefault: false)]
        members[ObjectIdentifier(declaration)] = NominalMembers()
        timerPublisherStorage = declaration
        return declaration
    }

    func isTimerPublisher(_ type: TypeRef) -> Bool {
        guard let timerPublisherStorage, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === timerPublisherStorage
    }

    private func timerChain(_ syntax: ExprSyntax) -> TimerChain? {
        guard let call = syntax.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self) else { return nil }
        if member.declName.baseName.text == "publish", member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "Timer" {
            return isUnshadowedLibraryName("Timer") ? TimerChain(publish: call, autoconnect: nil) : nil
        }
        guard member.declName.baseName.text == "autoconnect", let base = member.base, let inner = timerChain(base), inner.autoconnect == nil else { return nil }
        return TimerChain(publish: inner.publish, autoconnect: call)
    }

    func timerFieldDefault(_ pending: PendingFieldDefault) throws -> Expr? {
        guard let chain = timerChain(pending.value) else { return nil }
        let at = position(of: pending.value)
        guard structs["ContentView"] === pending.owner, viewStructs[ObjectIdentifier(pending.owner)] != nil else {
            throw failure(
                .unsupportedType,
                at: at,
                item: "a timer declared in \(pending.owner.name), which SwiftUI makes again, starting the timer over, whenever the view's parent runs its body",
                alternative: "declare the timer in ContentView, or \(taskLoopAlternative)"
            )
        }
        if pending.field.isStateBox {
            throw failure(.unsupportedType, at: at, item: "a timer held in a property wrapper", alternative: timerFormAlternative)
        }
        if pending.field.isMutable {
            throw failure(.unsupportedSyntax, at: at, item: "a timer declared with var", alternative: "declare it with let, as in let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()")
        }
        guard let autoconnect = chain.autoconnect else {
            throw failure(.unsupportedMember, at: at, item: "Timer.publish without autoconnect()", alternative: timerFormAlternative)
        }
        if !autoconnect.arguments.isEmpty || autoconnect.trailingClosure != nil {
            throw failure(.unsupportedSyntax, at: position(of: autoconnect), item: "arguments to autoconnect()", alternative: "write autoconnect()")
        }
        let interval = try timerInterval(of: chain.publish)
        let declaration = timerPublisherDeclaration
        guard solver.unify(pending.field.type, .structure(declaration)) else {
            throw failure(.typeMismatch, at: at, item: "timer stored in \(pending.field.name) of type \(solver.describe(pending.field.type))")
        }
        let key = timerProperties.count
        timerProperties.append(TimerProperty(key: key, interval: interval, field: pending.field))
        return Expr(.structInit(declaration, [integerConstant(key, at: at)]), type: .structure(declaration), position: at)
    }

    private func timerInterval(of publish: FunctionCallExprSyntax) throws -> Double {
        let at = position(of: publish)
        let labels = publish.arguments.map { $0.label?.text ?? "_" }
        guard labels == ["every", "on", "in"], publish.trailingClosure == nil else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "Timer.publish(\(labels.map { "\($0):" }.joined()))",
                alternative: "write Timer.publish(every: 1, on: .main, in: .common)"
            )
        }
        let arguments = Array(publish.arguments)
        let runLoop = text(of: arguments[1].expression)
        guard runLoop == ".main" || runLoop == "RunLoop.main" else {
            throw failure(.unsupportedMember, at: position(of: arguments[1]), item: "a timer on \(runLoop)", alternative: "write on: .main; programs run on the main run loop")
        }
        let mode = text(of: arguments[2].expression)
        guard mode == ".common" || mode == "RunLoop.Mode.common" else {
            throw failure(
                .unsupportedMember,
                at: position(of: arguments[2]),
                item: "a timer in the run loop mode \(mode), which stops firing while a control is tracked, as the engine cannot tell",
                alternative: "write in: .common"
            )
        }
        let every = arguments[0].expression
        guard let seconds = numberLiteral(every), seconds.isFinite else {
            throw failure(.unsupportedSyntax, at: position(of: every), item: "timer interval \(text(of: every))", alternative: "write the interval in seconds as a number, as in every: 1 or every: 0.1")
        }
        guard seconds >= smallestTimerInterval, seconds <= largestTimerInterval else {
            throw failure(
                .unsupportedMember,
                at: position(of: every),
                item: "timer interval \(text(of: every)), outside \(smallestTimerInterval) to \(Int(largestTimerInterval)) seconds; each tick runs program code and rebuilds the screen",
                alternative: "use an interval from \(smallestTimerInterval) seconds to one day"
            )
        }
        return seconds
    }

    private func numberLiteral(_ syntax: ExprSyntax) -> Double? {
        if let integer = syntax.as(IntegerLiteralExprSyntax.self) {
            return Double(integer.literal.text.replacingOccurrences(of: "_", with: ""))
        }
        if let float = syntax.as(FloatLiteralExprSyntax.self) {
            return Double(float.literal.text.replacingOccurrences(of: "_", with: ""))
        }
        if let prefixed = syntax.as(PrefixOperatorExprSyntax.self), prefixed.operator.text == "-" {
            return numberLiteral(prefixed.expression).map { -$0 }
        }
        return nil
    }

    func timerConstructionFailure(_ node: FunctionCallExprSyntax) -> ResolveAbort? {
        guard let member = node.calledExpression.as(MemberAccessExprSyntax.self), member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "Timer",
              isUnshadowedLibraryName("Timer") else { return nil }
        let at = position(of: node)
        switch member.declName.baseName.text {
        case "scheduledTimer":
            return failure(
                .unsupportedType,
                at: at,
                item: "Timer.scheduledTimer, whose Timer object and closure change state outside SwiftUI's updates",
                alternative: timerFormAlternative
            )
        case "publish":
            return failure(.unsupportedType, at: at, item: "Timer.publish here; the engine runs a timer only as a let property of ContentView", alternative: timerFormAlternative)
        default:
            return failure(.unsupportedType, at: at, item: "Timer.\(member.declName.baseName.text)", alternative: timerFormAlternative)
        }
    }

    func timerOperatorFailure(_ node: FunctionCallExprSyntax) -> ResolveAbort? {
        guard let member = node.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base, let chain = timerChain(base) else { return nil }
        guard member.declName.baseName.text != "autoconnect" || chain.autoconnect != nil else { return nil }
        return timerMemberFailure(member.declName.baseName.text, at: position(of: member.declName))
    }

    func timerMemberFailure(_ name: String, at: Int32) -> ResolveAbort {
        failure(.unsupportedMember, at: at, item: "\(name) of a timer publisher", alternative: timerUseAlternative)
    }

    func timerReceiver(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of onReceive")
        }
        var closureSyntax: ExprSyntax? = call.trailingClosure.map(ExprSyntax.init)
        var publisherSyntax: ExprSyntax?
        for argument in call.arguments {
            switch argument.label?.text {
            case nil where publisherSyntax == nil:
                publisherSyntax = argument.expression
            case "perform" where closureSyntax == nil && argument.expression.is(ClosureExprSyntax.self):
                closureSyntax = argument.expression
            default:
                throw failure(.unsupportedSyntax, at: position(of: argument), item: "onReceive argument \(text(of: argument))", alternative: "write .onReceive(timer) { date in ... }")
            }
        }
        guard let publisherSyntax, let closureSyntax else {
            throw failure(.unsupportedSyntax, at: at, item: "onReceive without a publisher and a closure", alternative: "write .onReceive(timer) { date in ... }")
        }
        let property = try receivedTimer(publisherSyntax)
        let place = receiverPlace(call)
        if case .followedBy(let modifier) = place {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "modifier \(modifier) after onReceive, which can give the subscription a new identity, so SwiftUI subscribes again and starts the timer over",
                alternative: "apply .onReceive(timer) after \(modifier), as the last modifier"
            )
        }
        guard case .outermost = place else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "onReceive below the outermost views of ContentView's body, where SwiftUI subscribes again as views come and go",
                alternative: "apply .onReceive(timer) to the outermost view of ContentView's body, or to a view inside a VStack, HStack, ZStack or Group there, and decide inside the closure what to do"
            )
        }
        guard !receivedTimerKeys.contains(property.key) else {
            throw failure(.unsupportedMember, at: at, item: "a second onReceive of the same timer", alternative: "do all the work in one onReceive")
        }
        receivedTimerKeys.append(property.key)
        let actionType = TypeRef.function(parameters: [.date], result: .void)
        let action = try coerce(try escapingArgument(closureSyntax, expected: actionType), to: actionType, syntax: closureSyntax)
        let receivedView = Variable(name: "", isMutable: false, type: .view, owner: currentFunction)
        let actionValue = Variable(name: "", isMutable: false, type: actionType, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let node = Expr(.view(api: timerReceiverViewAPI, arguments: [
            Expr(.variable(receivedView), type: .view, position: at),
            timerCallback(calling: actionValue, at: at),
            integerConstant(property.key, at: at),
            Expr(.floatLiteral(property.interval), type: .double, position: at),
        ]), type: .view, position: at)
        return Expr(.viewStatements([
            .declare(receivedView, receiver),
            .declare(actionValue, action),
            .assign(target: Expr(.variable(result), type: .view, position: at), value: node, position: at),
        ], result: result), type: .view, position: at)
    }

    private func timerCallback(calling action: Variable, at: Int32) -> Expr {
        let function = FunctionDecl(name: "onReceive", position: at)
        function.parent = currentFunction
        function.result = .void
        action.isCaptured = true
        function.captures = [action]
        let date = library(.timerFireDate, [], .date, at: at)
        function.body = [.expression(Expr(.closureCall(Expr(.variable(action), type: action.type, position: at), [date]), type: .void, position: at))]
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func receivedTimer(_ syntax: ExprSyntax) throws -> TimerProperty {
        let at = position(of: syntax)
        let publisher = try expression(syntax)
        guard isTimerPublisher(publisher.type) else {
            if solver.isPoisoned(publisher.type) { throw ResolveAbort() }
            throw failure(.unsupportedMember, at: at, item: "onReceive of \(text(of: syntax))", alternative: publisherAlternative)
        }
        guard let property = timerProperty(readBy: publisher) else {
            throw failure(.unsupportedMember, at: at, item: "onReceive of a timer that is not read directly from ContentView's own property", alternative: "write .onReceive(timer) in ContentView's body")
        }
        return property
    }

    private func timerProperty(readBy value: Expr) -> TimerProperty? {
        guard case .field(let base, let index) = value.kind, case .variable(let variable) = base.kind, variable === currentFunction.selfVariable || isSelfOfRootView(variable),
              case .structure(let structure) = solver.shallow(base.type), structure === structs["ContentView"], structure.fields.indices.contains(index) else { return nil }
        let field = structure.fields[index]
        return timerProperties.first { $0.field === field }
    }

    private func isSelfOfRootView(_ variable: Variable) -> Bool {
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if current.selfVariable === variable { return true }
            function = current.parent
        }
        return false
    }

    func timerCancellation(_ node: FunctionCallExprSyntax) throws -> Expr? {
        guard let cancel = node.calledExpression.as(MemberAccessExprSyntax.self), cancel.declName.baseName.text == "cancel",
              let connectCall = cancel.base?.as(FunctionCallExprSyntax.self),
              let connect = connectCall.calledExpression.as(MemberAccessExprSyntax.self), connect.declName.baseName.text == "connect",
              let upstream = connect.base?.as(MemberAccessExprSyntax.self), upstream.declName.baseName.text == "upstream",
              let timerSyntax = upstream.base, namesTimerProperty(timerSyntax) else { return nil }
        let timer = try expression(timerSyntax)
        guard isTimerPublisher(timer.type) else { return nil }
        let at = position(of: node)
        guard node.arguments.isEmpty, node.trailingClosure == nil, connectCall.arguments.isEmpty, connectCall.trailingClosure == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments in timer.upstream.connect().cancel()", alternative: "write timer.upstream.connect().cancel()")
        }
        guard let property = timerProperty(readBy: timer) else {
            throw failure(.unsupportedMember, at: at, item: "cancelling a timer that is not read directly from ContentView's own property", alternative: "write timer.upstream.connect().cancel() in ContentView")
        }
        guard cancelsInsideAnAction(node) else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "timer.upstream.connect().cancel() outside an action, which can run before SwiftUI subscribes, where Combine would start the timer again",
                alternative: "cancel the timer inside the onReceive closure, a Button action, onAppear, onChange, onTapGesture or task"
            )
        }
        return library(.cancelTimer, [integerConstant(property.key, at: at)], .void, at: at)
    }

    private func namesTimerProperty(_ syntax: ExprSyntax) -> Bool {
        let name: String
        if let reference = syntax.as(DeclReferenceExprSyntax.self) {
            name = reference.baseName.text
        } else if let member = syntax.as(MemberAccessExprSyntax.self), member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" {
            name = member.declName.baseName.text
        } else {
            return false
        }
        return timerProperties.contains { $0.field.name == name }
    }

    private func receiverPlace(_ node: FunctionCallExprSyntax) -> ReceiverPlace {
        var current = Syntax(node)
        var restartingModifier: String?
        while let parent = current.parent {
            if let member = parent.as(MemberAccessExprSyntax.self), member.base?.id == current.id,
               let call = member.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == member.id {
                let name = member.declName.baseName.text
                if restartingModifier == nil, !modifiersKeepingSubscriptions.contains(name) || viewExtensionMethods[name] != nil || declaredFunctionNames.contains(name) {
                    restartingModifier = name
                }
                current = Syntax(call)
                continue
            }
            if parent.is(ReturnStmtSyntax.self) {
                current = parent
                continue
            }
            guard let item = parent.as(CodeBlockItemSyntax.self), let list = item.parent?.as(CodeBlockItemListSyntax.self) else { return .nested }
            if let closure = list.parent?.as(ClosureExprSyntax.self) {
                guard let container = closure.parent?.as(FunctionCallExprSyntax.self), container.trailingClosure?.id == closure.id,
                      container.additionalTrailingClosures.isEmpty,
                      let name = container.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text,
                      rootContainerNames.contains(name), isUnshadowedLibraryName(name) else { return .nested }
                current = Syntax(container)
                continue
            }
            guard isRootBodyAccessor(list) else { return .nested }
            return restartingModifier.map(ReceiverPlace.followedBy) ?? .outermost
        }
        return .nested
    }

    private func isLibraryAction(_ name: String) -> Bool {
        guard !declaredFunctionNames.contains(name), viewExtensionMethods[name] == nil else { return false }
        return name != "Button" || isUnshadowedLibraryName("Button")
    }

    var declaredFunctionNames: Set<String> {
        if let foundFunctionNames { return foundFunctionNames }
        let finder = FunctionNameFinder(viewMode: .sourceAccurate)
        if let sourceTree { finder.walk(sourceTree) }
        foundFunctionNames = finder.names
        return finder.names
    }

    private func cancelsInsideAnAction(_ node: FunctionCallExprSyntax) -> Bool {
        var current = Syntax(node)
        while let parent = current.parent {
            if parent.is(FunctionDeclSyntax.self) || parent.is(InitializerDeclSyntax.self) || parent.is(AccessorDeclSyntax.self)
                || parent.is(AccessorBlockSyntax.self) || parent.is(SourceFileSyntax.self) {
                return false
            }
            guard let closure = parent.as(ClosureExprSyntax.self) else {
                current = parent
                continue
            }
            var owner = closure.parent
            if owner?.is(LabeledExprSyntax.self) == true { owner = owner?.parent?.parent }
            guard let call = owner?.as(FunctionCallExprSyntax.self) else { return false }
            let name = call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
                ?? call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text
            guard let name else { return false }
            if cancellingActionNames.contains(name) { return isLibraryAction(name) }
            guard name == "withAnimation" else { return false }
            current = Syntax(call)
        }
        return false
    }

    private func isRootBodyAccessor(_ list: CodeBlockItemListSyntax) -> Bool {
        var accessorOwner: Syntax?
        if let block = list.parent?.as(AccessorBlockSyntax.self) {
            accessorOwner = block.parent
        } else if let block = list.parent?.as(CodeBlockSyntax.self), let accessor = block.parent?.as(AccessorDeclSyntax.self),
                  accessor.accessorSpecifier.tokenKind == .keyword(.get), let accessors = accessor.parent?.parent?.as(AccessorBlockSyntax.self) {
            accessorOwner = accessors.parent
        }
        guard let binding = accessorOwner?.as(PatternBindingSyntax.self), binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "body",
              let variable = binding.parent?.parent?.as(VariableDeclSyntax.self),
              let structure = variable.parent?.parent?.parent?.parent?.as(StructDeclSyntax.self), structure.name.text == "ContentView",
              structure.parent?.parent?.parent?.is(SourceFileSyntax.self) == true else { return false }
        return true
    }

    func finishTimers() {
        guard !timerProperties.isEmpty else { return }
        for at in rootViewCreations.sorted() {
            report(
                .unsupportedSyntax,
                at: at,
                item: "ContentView created inside the program, which starts its timer over each time it is created",
                alternative: "show ContentView only as the root view, and keep other screens in views of their own"
            )
        }
    }
}

private final class FunctionNameFinder: SyntaxVisitor {
    var names: Set<String> = []

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        names.insert(node.name.text)
        return .visitChildren
    }
}
