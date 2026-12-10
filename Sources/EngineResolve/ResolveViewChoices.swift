import EngineDiagnostics
import EngineIR
import SwiftSyntax

enum ExactViewType: Equatable {
    case swiftUI(String)
    case childView(ObjectIdentifier, name: String)

    var name: String {
        switch self {
        case .swiftUI(let name): name
        case .childView(_, let name): name
        }
    }
}

struct ViewLocalCapture: Hashable {
    let variable: ObjectIdentifier
    let position: Int32
}

struct ViewChoiceBranch {
    let expression: Expr
    let type: ExactViewType
}

extension Resolver {
    func parenthesizedView(_ syntax: ExprSyntax) -> ExprSyntax? {
        guard let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1,
              let only = tuple.elements.first, only.label == nil else {
            return nil
        }
        return only.expression
    }

    func viewTernaryFold(_ syntax: ExprSyntax) throws -> FoldedExpr? {
        if let ternary = syntax.as(TernaryExprSyntax.self) {
            return .ternary(.leaf(ternary.condition), ternary.thenExpression, .leaf(ternary.elseExpression))
        }
        guard let sequence = syntax.as(SequenceExprSyntax.self),
              sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }) else {
            return nil
        }
        let folded = try fold(sequence)
        guard case .ternary = folded else { return nil }
        return folded
    }

    func viewTernary(_ folded: FoldedExpr, at: Int32) throws -> (expression: Expr, concreteType: String?) {
        let branch = try choiceBranch(folded, at: at)
        return (placed(branch, at: at), concreteTypeName(of: branch.type))
    }

    private func concreteTypeName(of type: ExactViewType) -> String {
        switch type {
        case .swiftUI(let name): name
        case .childView(_, let name): childViewTypePrefix + name
        }
    }

    func viewIfExpression(_ syntax: IfExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        return placed(try ifChoiceBranch(syntax), at: at)
    }

    func viewSwitchExpression(_ syntax: SwitchExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        var chosen: ExactViewType?
        let statement = try switchOver(syntax) { body, _ in
            let branch = try singleExpressionBranch(body, owner: "switch", at: at)
            if let chosen {
                try requireSameViewType(chosen, branch.type, at: body.first.map { position(of: $0) } ?? at)
            }
            chosen = branch.type
            return [.assign(target: Expr(.variable(result), type: .view, position: at), value: branch.expression, position: at)]
        }
        guard let chosen else {
            throw failure(.unsupportedSyntax, at: at, item: "switch with no cases as a view helper")
        }
        let choice = Expr(.viewStatements([statement], result: result), type: .view, position: at)
        return placed(ViewChoiceBranch(expression: choice, type: chosen), at: at)
    }

    func singleViewValue(_ syntax: ExprSyntax) throws -> Expr {
        if let conditional = syntax.as(IfExprSyntax.self) {
            return try viewIfExpression(conditional)
        }
        if let choice = syntax.as(SwitchExprSyntax.self) {
            return try viewSwitchExpression(choice)
        }
        return try viewExpression(syntax).expression
    }

    private func placed(_ branch: ViewChoiceBranch, at: Int32) -> Expr {
        guard case .childView = branch.type else { return branch.expression }
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, branch.expression), type: .view, position: at)
    }

    private func choiceBranch(_ folded: FoldedExpr, at: Int32) throws -> ViewChoiceBranch {
        try enterNestedView(at: at)
        defer { viewDepth -= 1 }
        switch folded {
        case .leaf(let syntax):
            return try leafBranch(syntax)
        case .ternary(let condition, let then, let otherwise):
            let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: condition.position(using: self))
            let first = try leafBranch(then)
            let second = try choiceBranch(otherwise, at: otherwise.position(using: self))
            try requireSameViewType(first.type, second.type, at: otherwise.position(using: self))
            return ViewChoiceBranch(expression: Expr(.ternary(test, first.expression, second.expression), type: .view, position: at), type: first.type)
        default:
            throw failure(.unsupportedSyntax, at: folded.position(using: self), item: "expression \(text(of: folded)) as a view")
        }
    }

    private func leafBranch(_ syntax: ExprSyntax) throws -> ViewChoiceBranch {
        let inner = withoutViewParentheses(syntax)
        if let folded = try viewTernaryFold(inner) {
            return try choiceBranch(folded, at: position(of: inner))
        }
        let resolved = try viewExpression(inner)
        guard let type = exactViewType(of: inner, resolved) else {
            throw failure(
                .unsupportedSyntax,
                at: position(of: inner),
                item: "view \(text(of: inner)) in a choice of views, whose type the engine cannot compare with the other branch's",
                alternative: "choose with if and else in a view builder, or move the modifiers after the choice, as in (flag ? Text(\"a\") : Text(\"b\")).padding()"
            )
        }
        return ViewChoiceBranch(expression: withoutViewScope(resolved.expression, of: type), type: type)
    }

    private func ifChoiceBranch(_ syntax: IfExprSyntax) throws -> ViewChoiceBranch {
        let at = position(of: syntax)
        try enterNestedView(at: at)
        defer { viewDepth -= 1 }
        guard syntax.conditions.count <= maximumChoiceConditions else {
            throw failure(.unsupportedSyntax, at: at, item: "too many conditions in an if")
        }
        var condition: Expr?
        for element in syntax.conditions {
            guard case .expression(let value) = element.condition else {
                throw failure(
                    .unsupportedSyntax,
                    at: position(of: element),
                    item: "if expression with a binding or pattern condition as a view helper",
                    alternative: "mark the helper @ViewBuilder"
                )
            }
            let test = try coerce(try expression(value, expected: .bool), to: .bool, syntax: value)
            condition = condition.map { Expr(.logicalAnd($0, test), type: .bool, position: at) } ?? test
        }
        guard let condition else {
            throw failure(.unsupportedSyntax, at: at, item: "if without a condition")
        }
        guard let elseBody = syntax.elseBody else {
            throw failure(.unsupportedSyntax, at: at, item: "if expression without an else branch as a view helper", alternative: "add an else branch, or mark the helper @ViewBuilder")
        }
        let first = try singleExpressionBranch(syntax.body.statements, owner: "if", at: position(of: syntax.body))
        let second: ViewChoiceBranch
        let secondPosition: Int32
        switch elseBody {
        case .codeBlock(let block):
            secondPosition = block.statements.first.map { position(of: $0) } ?? position(of: block)
            second = try singleExpressionBranch(block.statements, owner: "if", at: position(of: block))
        case .ifExpr(let next):
            secondPosition = position(of: next)
            second = try ifChoiceBranch(next)
        }
        try requireSameViewType(first.type, second.type, at: secondPosition)
        return ViewChoiceBranch(expression: Expr(.ternary(condition, first.expression, second.expression), type: .view, position: at), type: first.type)
    }

    private func singleExpressionBranch(_ items: CodeBlockItemListSyntax, owner: String, at: Int32) throws -> ViewChoiceBranch {
        guard items.count == 1, let item = items.first, let value = expressionItem(item) else {
            throw failure(
                .unsupportedSyntax,
                at: items.first.map { position(of: $0) } ?? at,
                item: "\(owner) expression branch that is not one view expression",
                alternative: "write one view in each branch, or mark the helper @ViewBuilder"
            )
        }
        if let nested = value.as(IfExprSyntax.self) {
            return try ifChoiceBranch(nested)
        }
        if value.is(SwitchExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: value), item: "switch expression nested in a branch of a view helper", alternative: "mark the helper @ViewBuilder")
        }
        return try leafBranch(value)
    }

    private func expressionItem(_ item: CodeBlockItemSyntax) -> ExprSyntax? {
        switch item.item {
        case .expr(let value): value
        case .stmt(let statement): statement.as(ExpressionStmtSyntax.self)?.expression
        case .decl: nil
        }
    }

    private func requireSameViewType(_ first: ExactViewType, _ second: ExactViewType, at: Int32) throws {
        guard first != second else { return }
        throw failure(
            .typeMismatch,
            at: at,
            item: "choice between views of different types, \(first.name) and \(second.name)",
            alternative: "choose with if and else in a view builder"
        )
    }

    private func withoutViewParentheses(_ syntax: ExprSyntax) -> ExprSyntax {
        var current = syntax
        while let inner = parenthesizedView(current) {
            current = inner
        }
        return current
    }

    private func withoutViewScope(_ expression: Expr, of type: ExactViewType) -> Expr {
        guard case .childView = type, case .viewScope(_, let inner) = expression.kind else { return expression }
        return inner
    }

    private func exactViewType(of syntax: ExprSyntax, _ resolved: (expression: Expr, concreteType: String?)) -> ExactViewType? {
        guard let concrete = resolved.concreteType else { return nil }
        if concrete.hasPrefix(childViewTypePrefix) {
            return exactChildViewType(syntax, resolved.expression)
        }
        return nonGenericSwiftUIViews.contains(concrete) ? .swiftUI(concrete) : nil
    }

    private func exactChildViewType(_ syntax: ExprSyntax, _ expression: Expr) -> ExactViewType? {
        guard let call = syntax.as(FunctionCallExprSyntax.self),
              let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
              !isMixedViewName(callee.baseName.text),
              let structure = structNamed(callee.baseName.text), !isErasedViewStruct(structure),
              case .viewScope(_, let inner) = expression.kind, case .call(let body, _) = inner.kind else {
            return nil
        }
        return .childView(ObjectIdentifier(body), name: structure.name)
    }
}

extension Resolver {
    func declaresConformanceWhereWritten(_ node: some SyntaxProtocol, to protocolName: String) -> Bool {
        var current = node.parent
        while let ancestor = current {
            if let clause = ancestor.asProtocol(DeclGroupSyntax.self)?.inheritanceClause {
                return clause.inheritedTypes.contains { text(of: $0.type) == protocolName }
            }
            if ancestor.is(ExtensionDeclSyntax.self) || ancestor.is(StructDeclSyntax.self) || ancestor.is(ClassDeclSyntax.self) || ancestor.is(EnumDeclSyntax.self) {
                return false
            }
            current = ancestor.parent
        }
        return false
    }

    func isBuilderRequirement(_ node: FunctionDeclSyntax, owner: TypeRef?) -> Bool {
        guard case .structure(let structure)? = owner, node.signature.parameterClause.parameters.count == 1,
              let label = node.signature.parameterClause.parameters.first?.firstName.text else {
            return false
        }
        if viewModifierStructs[ObjectIdentifier(structure)] != nil {
            return node.name.text == "body" && label == "content" && declaresConformanceWhereWritten(node, to: "ViewModifier")
        }
        if let style = customStyleStructs[ObjectIdentifier(structure)] {
            return node.name.text == "makeBody" && label == "configuration" && declaresConformanceWhereWritten(node, to: style.rawValue)
        }
        return false
    }

    func isModifierOrStyle(_ owner: TypeRef) -> Bool {
        guard case .structure(let structure) = owner else { return false }
        return viewModifierStructs[ObjectIdentifier(structure)] != nil || customStyleStructs[ObjectIdentifier(structure)] != nil
    }

    func hasTopLevelReturn(_ syntax: CodeBlockItemListSyntax) -> Bool {
        syntax.contains { item in
            if case .stmt(let statement) = item.item { return statement.is(ReturnStmtSyntax.self) }
            return false
        }
    }

    func plainViewBody(_ syntax: CodeBlockItemListSyntax, of function: FunctionDecl) -> [Stmt] {
        let diagnosticCount = diagnostics.count
        do {
            try requireOneFinalReturn(syntax, of: function)
            try rejectViewsBeforeReturn(syntax, of: function)
        } catch {
            noteAbort(since: diagnosticCount, at: function.position)
            return []
        }
        let outer = plainViewFunction
        plainViewFunction = function
        defer { plainViewFunction = outer }
        return statements(syntax, isTopLevel: false)
    }

    private func requireOneFinalReturn(_ syntax: CodeBlockItemListSyntax, of function: FunctionDecl) throws {
        let finder = ReturnFinder(viewMode: .sourceAccurate)
        finder.walk(syntax)
        let final = syntax.last.flatMap { item -> ReturnStmtSyntax? in
            if case .stmt(let statement) = item.item { return statement.as(ReturnStmtSyntax.self) }
            return nil
        }
        if let early = finder.returns.first(where: { $0.id != final?.id }) {
            throw failure(
                .unsupportedSyntax,
                at: position(of: early),
                item: "return before the end of \(function.name), which returns a view",
                alternative: "end \(function.name) with its only return, or mark it @ViewBuilder and choose with if and else without return"
            )
        }
    }

    private func rejectViewsBeforeReturn(_ syntax: CodeBlockItemListSyntax, of function: FunctionDecl) throws {
        let finder = ExpressionStatementFinder(viewMode: .sourceAccurate)
        finder.walk(syntax)
        for value in finder.expressions where !finder.localNames.contains(chainRootName(value) ?? "") && isViewConstruction(value) {
            throw failure(
                .unsupportedSyntax,
                at: position(of: value),
                item: "view \(text(of: value)) as a statement in \(function.name), which ends in return, so Swift builds the view and discards it",
                alternative: "remove the return so the view builder places every view, or remove the unused view"
            )
        }
    }

    private func chainRootName(_ syntax: ExprSyntax) -> String? {
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                current = call.calledExpression
            } else if let member = current.as(MemberAccessExprSyntax.self), let base = member.base {
                current = base
            } else {
                return current.as(DeclReferenceExprSyntax.self)?.baseName.text
            }
        }
    }

    private func isViewConstruction(_ syntax: ExprSyntax) -> Bool {
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                if let member = call.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
                    current = base
                    continue
                }
                guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) else { return false }
                let name = callee.baseName.text
                if lookup(name) != nil || visibleGlobalFunctions(name) != nil { return isViewHelperReference(current) }
                if let structure = structNamed(name) { return viewStructs[ObjectIdentifier(structure)] != nil }
                return importedAPIs("\(name).init").contains { !$0.isValueOnly }
            }
            if let member = current.as(MemberAccessExprSyntax.self), let base = member.base {
                current = base
                continue
            }
            return isViewHelperReference(current)
        }
    }

    func plainViewReturnValue(_ syntax: ExprSyntax) throws -> Expr? {
        guard let plainViewFunction, currentFunction === plainViewFunction else { return nil }
        return try singleViewValue(syntax)
    }

    func markViewBuilderVariables(_ names: [String]) {
        for name in names {
            guard let variable = scope.variables[name], variable.isMutable else { continue }
            viewBuilderVariables[ObjectIdentifier(variable)] = variable
        }
    }

    func rejectViewBuilderVariableChange(_ variable: Variable, at: Int32) throws {
        guard viewBuilderVariables[ObjectIdentifier(variable)] === variable else { return }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "change to var \(variable.name), declared in a view builder, which content SwiftUI builds later can still read",
            alternative: "declare it with let and compute the value first, or keep the value in @State"
        )
    }

    func recordCapturedMutation(of variable: Variable) {
        guard !variable.isFileScope, variable.owner !== currentFunction, !variable.name.isEmpty, !variable.name.hasPrefix("$"),
              variable.name != "self", let escaping = firstFunctionThatMayEscape(from: currentFunction, upTo: variable.owner) else {
            return
        }
        let key = ViewLocalCapture(variable: ObjectIdentifier(variable), position: escaping.position)
        guard viewLocalCaptureKeys.insert(key).inserted else { return }
        viewLocalCaptures.append((variable, escaping.position))
    }

    private func firstFunctionThatMayEscape(from function: FunctionDecl, upTo owner: FunctionDecl) -> FunctionDecl? {
        var current: FunctionDecl? = function
        while let candidate = current, candidate !== owner {
            if !isKnownNonEscapingClosure(candidate) { return candidate }
            current = candidate.parent
        }
        return nil
    }

    private func isKnownNonEscapingClosure(_ function: FunctionDecl) -> Bool {
        guard let closure = closureSyntaxes[ObjectIdentifier(function)] else { return false }
        let call: FunctionCallExprSyntax?
        if let trailing = closure.parent?.as(FunctionCallExprSyntax.self), trailing.trailingClosure?.id == closure.id {
            call = trailing
        } else if let argument = closure.parent?.as(LabeledExprSyntax.self) {
            call = argument.parent?.parent?.as(FunctionCallExprSyntax.self)
        } else {
            call = nil
        }
        guard let call else { return false }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return member.base != nil && nonEscapingClosureMethods.contains(member.declName.baseName.text)
        }
        return call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "withAnimation"
    }

    func checkViewLocalCaptures() {
        guard !viewBodyFunctions.isEmpty else { return }
        var reported: Set<Diagnostic> = []
        for (variable, at) in viewLocalCaptures {
            let diagnostic = Diagnostic(
                code: .unsupportedSyntax,
                position: map.position(atUTF8Offset: at),
                item: "var \(variable.name) of \(variable.owner.name) changed by a closure that may outlive it, which a view can keep across updates while the engine builds the view again",
                alternative: "keep the value in @State, or change it only inside the function that declares it"
            )
            if reported.insert(diagnostic).inserted {
                diagnostics.append(diagnostic)
            }
        }
    }

}

private final class ExpressionStatementFinder: SyntaxVisitor {
    var expressions: [ExprSyntax] = []
    var localNames: Set<String> = []

    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        localNames.insert(node.identifier.text)
        return .skipChildren
    }

    override func visit(_ node: ReturnStmtSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: CodeBlockItemSyntax) -> SyntaxVisitorContinueKind {
        switch node.item {
        case .expr(let value):
            expressions.append(value)
        case .stmt(let statement):
            if let value = statement.as(ExpressionStmtSyntax.self)?.expression, !value.is(IfExprSyntax.self), !value.is(SwitchExprSyntax.self) {
                expressions.append(value)
            }
        case .decl:
            break
        }
        return .visitChildren
    }

    override func visit(_ node: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        localNames.insert(node.name.text)
        return .skipChildren
    }

    override func visit(_ node: AccessorBlockSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
}

private final class ReturnFinder: SyntaxVisitor {
    var returns: [ReturnStmtSyntax] = []

    override func visit(_ node: ReturnStmtSyntax) -> SyntaxVisitorContinueKind {
        returns.append(node)
        return .skipChildren
    }

    override func visit(_ node: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: AccessorBlockSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
}

private let maximumChoiceConditions = 64

private let nonEscapingClosureMethods: Set<String> = [
    "map", "compactMap", "flatMap", "filter", "forEach", "reduce", "sorted", "sort", "contains", "first", "firstIndex",
    "last", "lastIndex", "allSatisfy", "min", "max", "removeAll",
]

private let nonGenericSwiftUIViews: Set<String> = [
    "Text", "Image", "Color", "Divider", "Spacer", "EmptyView",
    "Circle", "Rectangle", "Capsule", "Ellipse", "RoundedRectangle", "UnevenRoundedRectangle", "ContainerRelativeShape",
]
