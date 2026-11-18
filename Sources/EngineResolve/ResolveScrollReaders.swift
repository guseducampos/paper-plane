import EngineDiagnostics
import EngineIR
import SwiftSyntax

let scrollReaderViewAPI = -69
let scrollTargetOwner = "scrollTo"
let scrollAnchorNames = ["top", "bottom", "center", "leading", "trailing", "topLeading", "topTrailing", "bottomLeading", "bottomTrailing"]
private let scrollReaderAlternative = "write ScrollViewReader { proxy in ScrollView { ... } } and call proxy.scrollTo(id) or proxy.scrollTo(id, anchor: .bottom) in an action, onChange or task"
let scrollToAlternative = "call proxy.scrollTo(id) or proxy.scrollTo(id, anchor: .bottom) with an anchor such as .top, .center or .bottom"

private let synchronousClosureMethods: Set<String> = [
    "map", "compactMap", "flatMap", "filter", "forEach", "reduce", "sorted", "sort", "first", "last", "firstIndex", "lastIndex",
    "contains", "allSatisfy", "min", "max", "drop", "prefix", "removeAll", "partition", "split", "count", "starts", "elementsEqual",
    "lexicographicallyPrecedes", "mapValues", "compactMapValues", "merge", "merging", "updateValue", "withAnimation", "callAsFunction",
]

private enum ScrollRequestSlot: Int, CaseIterable {
    case sequence
    case numberKey
    case textKey
    case isText
    case anchor
}

final class ScrollReaderTypes {
    let proxy: StructDecl

    init() {
        proxy = StructDecl(name: "ScrollViewProxy")
        proxy.fields = [
            StructField(name: "$sequence", isMutable: false, type: .stateBox(.int), hasDefault: false),
            StructField(name: "$numberKey", isMutable: false, type: .stateBox(.int), hasDefault: false),
            StructField(name: "$textKey", isMutable: false, type: .stateBox(.string), hasDefault: false),
            StructField(name: "$isText", isMutable: false, type: .stateBox(.bool), hasDefault: false),
            StructField(name: "$anchor", isMutable: false, type: .stateBox(.int), hasDefault: false),
        ]
        for field in proxy.fields {
            field.isStateBox = true
        }
    }
}

extension Resolver {
    var scrollReaders: ScrollReaderTypes {
        if let scrollReaderTypes { return scrollReaderTypes }
        let made = ScrollReaderTypes()
        scrollReaderTypes = made
        members[ObjectIdentifier(made.proxy)] = NominalMembers()
        return made
    }

    func isScrollProxy(_ type: TypeRef) -> Bool {
        guard let scrollReaderTypes, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === scrollReaderTypes.proxy
    }

    func scrollViewReader(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let content = try scrollReaderContent(call, at: at)
        let parameter = try scrollReaderParameter(content, at: at)
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let proxyType = TypeRef.structure(scrollReaders.proxy)
        let slot = { (requestSlot: ScrollRequestSlot) -> Expr in
            let (defaultValue, type) = self.scrollSlotDefault(requestSlot, at: at)
            return Expr(.stateSlot(index: requestSlot.rawValue, defaultValue: defaultValue), type: .stateBox(type), position: at)
        }
        let value = { (requestSlot: ScrollRequestSlot) -> Expr in
            Expr(.stateValue(slot(requestSlot)), type: self.scrollSlotDefault(requestSlot, at: at).type, position: at)
        }
        let proxyValue = Expr(.structInit(scrollReaders.proxy, ScrollRequestSlot.allCases.map(slot)), type: proxyType, position: at)
        return try withScope {
            let proxy = Variable(name: parameter ?? "_", isMutable: false, type: proxyType, owner: currentFunction)
            if let parameter {
                scope.variables[parameter] = proxy
            }
            let children = try viewBuilderChildren(content.statements)
            let built = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
            let reader = Expr(.view(api: scrollReaderViewAPI, arguments: ScrollRequestSlot.allCases.map(value) + [childrenList(children, at: at)]), type: .view, position: at)
            let statements: [Stmt] = [
                .declare(proxy, proxyValue),
                .assign(target: Expr(.variable(built), type: .view, position: at), value: reader, position: at),
            ]
            nextViewSite += 1
            return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(statements, result: built), type: .view, position: at)), type: .view, position: at)
        }
    }

    private func scrollSlotDefault(_ slot: ScrollRequestSlot, at: Int32) -> (defaultValue: Expr, type: TypeRef) {
        switch slot {
        case .sequence, .numberKey: (Expr(.integerLiteral(0, 0), type: .int, position: at), .int)
        case .anchor: (Expr(.integerLiteral(-1, -1), type: .int, position: at), .int)
        case .textKey: (Expr(.stringLiteral(""), type: .string, position: at), .string)
        case .isText: (Expr(.boolLiteral(false), type: .bool, position: at), .bool)
        }
    }

    private func scrollReaderContent(_ call: FunctionCallExprSyntax, at: Int32) throws -> ClosureExprSyntax {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of ScrollViewReader", alternative: scrollReaderAlternative)
        }
        if let trailing = call.trailingClosure, call.arguments.isEmpty {
            return trailing
        }
        if call.trailingClosure == nil, call.arguments.count == 1, let only = call.arguments.first, only.label?.text == "content",
           let closure = only.expression.as(ClosureExprSyntax.self) {
            return closure
        }
        throw failure(.unsupportedSyntax, at: at, item: "ScrollViewReader arguments", alternative: scrollReaderAlternative)
    }

    private func scrollReaderParameter(_ content: ClosureExprSyntax, at: Int32) throws -> String? {
        guard let signature = content.signature else {
            throw failure(.unsupportedSyntax, at: at, item: "ScrollViewReader content without a named parameter", alternative: scrollReaderAlternative)
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, let name = names.first else {
            throw failure(.unsupportedSyntax, at: position(of: signature), item: "ScrollViewReader content signature \(text(of: signature))", alternative: scrollReaderAlternative)
        }
        switch name.name.tokenKind {
        case .identifier(let text): return text
        case .wildcard: return nil
        default: throw failure(.unsupportedSyntax, at: position(of: name), item: "ScrollViewReader parameter \(text(of: name))", alternative: scrollReaderAlternative)
        }
    }

    func scrollProxyMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isScrollProxy(base.type) else { return nil }
        let labels = callArguments.items.map(\.label)
        guard name == "scrollTo", labels == [nil] || labels == [nil, "anchor"] else {
            throw failure(.unsupportedMember, at: at, item: "ScrollViewProxy.\(name)(\(labelList(callArguments)))", alternative: scrollToAlternative)
        }
        if case .variable(let proxy) = base.kind, runsWhileTheBodyRuns(readerOwner: proxy.owner) {
            throw failure(.unsupportedSyntax, at: at, item: "proxy.scrollTo while the view's body runs", alternative: scrollReaderAlternative)
        }
        let firstVariable = solver.variableCount
        let id = try expression(callArguments.items[0].value)
        if solver.isLiteralVariable(id.type) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        let key = try rowKey(id, owner: scrollTargetOwner, at: position(of: callArguments.items[0].value))
        let anchor = try callArguments.items.count == 2 ? scrollAnchorIndex(callArguments.items[1].value) : -1
        let isText = solver.shallow(key.type) == .string
        scrollTargetTypes.append((id.type, isText, position(of: callArguments.items[0].value)))
        let field = { (slot: ScrollRequestSlot, type: TypeRef) in
            Expr(.bindingValue(Expr(.field(base, slot.rawValue), type: .stateBox(type), position: at)), type: type, position: at)
        }
        let locals = LoopLocals(resolver: self, at: at)
        let done = locals.variable("$scrolled", .void)
        let sequence = field(.sequence, .int)
        var statements: [Stmt] = [
            .assign(target: field(isText ? .textKey : .numberKey, isText ? .string : .int), value: key, position: at),
            .assign(target: field(.isText, .bool), value: Expr(.boolLiteral(isText), type: .bool, position: at), position: at),
            .assign(target: field(.anchor, .int), value: locals.integer(anchor), position: at),
        ]
        statements.append(.assign(target: sequence, value: Expr(.arithmetic(.add, sequence, locals.integer(1)), type: .int, position: at), position: at))
        return locals.value(statements, result: done)
    }

    private func runsWhileTheBodyRuns(readerOwner: FunctionDecl) -> Bool {
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if current === readerOwner { return true }
            if isViewThunk(current) {
                function = current.parent
                continue
            }
            guard let syntax = closureSyntaxes[ObjectIdentifier(current)], runsWhereItIsWritten(syntax) else { return false }
            function = current.parent
        }
        return false
    }

    private func runsWhereItIsWritten(_ closure: ClosureExprSyntax) -> Bool {
        if closure.parent?.is(PatternBindingSyntax.self) == true || closure.parent?.is(InitializerClauseSyntax.self) == true {
            return true
        }
        let call: FunctionCallExprSyntax?
        if let direct = closure.parent?.as(FunctionCallExprSyntax.self) {
            if direct.calledExpression.id == ExprSyntax(closure).id { return true }
            call = direct
        } else {
            call = closure.parent?.parent?.as(FunctionCallExprSyntax.self) ?? closure.parent?.parent?.parent?.as(FunctionCallExprSyntax.self)
        }
        guard let call else { return false }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return synchronousClosureMethods.contains(member.declName.baseName.text)
        }
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return reference.baseName.text.first?.isLowercase == true
        }
        return true
    }

    private func scrollAnchorIndex(_ syntax: ExprSyntax) throws -> Int {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base == nil || member.base.map({ text(of: $0) == "UnitPoint" }) == true,
              let index = scrollAnchorNames.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "scrollTo anchor \(text(of: syntax))", alternative: scrollToAlternative)
        }
        return index
    }

    func finishScrollTargets() {
        for target in scrollTargetTypes {
            let type = solver.shallow(target.type)
            if hasConstantRangeRows, !target.isText {
                report(
                    .unsupportedType,
                    at: target.position,
                    item: "scrollTo id of type \(solver.describe(type)) in a program with a ForEach over a constant range, whose rows have no id to scroll to",
                    alternative: "write ForEach(0..<count, id: \\.self) for rows the program scrolls to, or scroll to String ids"
                )
                continue
            }
            let sameKind = viewIdentityTypes.filter { $0.isText == target.isText }.map { solver.shallow($0.type) }
            guard sameKind.contains(type) else {
                report(
                    .unsupportedType,
                    at: target.position,
                    item: "scrollTo id of type \(solver.describe(type)), which no view in the program uses as its id",
                    alternative: "scroll to an id of the type a ForEach or .id(_:) gives its views"
                )
                continue
            }
            if let other = sameKind.first(where: { $0 != type }) {
                report(
                    .unsupportedType,
                    at: target.position,
                    item: "scrollTo id of type \(solver.describe(type)) in a program whose views also use ids of type \(solver.describe(other))",
                    alternative: "give every view the program scrolls to an id of one type"
                )
            }
        }
    }
}
