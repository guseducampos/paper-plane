import EngineDiagnostics
import EngineIR
import SwiftSyntax

let swiftUIViewNames: Set<String> = ["Text", "VStack"]

private let rootViewName = "ContentView"

extension Resolver {
    func findSwiftUIImport(in tree: SourceFileSyntax) {
        importsSwiftUI = tree.statements.contains { item in
            guard case .decl(let declaration) = item.item, let node = declaration.as(ImportDeclSyntax.self) else {
                return false
            }
            return text(of: node.path) == "SwiftUI"
        }
    }

    func isViewConformance(_ inheritance: InheritanceClauseSyntax?, declaredTypes: Set<String>) -> Bool {
        guard importsSwiftUI, !declaredTypes.contains("View"), let inheritance,
              inheritance.inheritedTypes.count == 1, let inherited = inheritance.inheritedTypes.first else {
            return false
        }
        return text(of: inherited.type) == "View"
    }

    func checkViewConformances() {
        for (identifier, at) in viewStructs {
            guard let table = members[identifier] else { continue }
            guard let body = table.computed["body"] else {
                report(.typeMismatch, at: at, item: "a View needs var body: some View")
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
        let functionScope = Scope(parent: mainScope)
        deferredBodies.append(DeferredBody { [unowned self] in
            withFunctionContext(function, scope: functionScope) {
                let start = solver.variableCount
                defer { finishStatement(typeVariablesFrom: start) }
                if let root = try? structInitializer(structure, CallArguments(items: []), at: at) {
                    let view = Expr(.call(body, [root]), type: .view, position: at)
                    function.body = [.returnValue(view, position: at)]
                }
            }
        })
        return function
    }

    func resolveViewBody(of function: FunctionDecl, statementsOf syntax: CodeBlockItemListSyntax, scope functionScope: Scope) {
        withFunctionContext(function, scope: functionScope) {
            let start = solver.variableCount
            defer { finishStatement(typeVariablesFrom: start) }
            do {
                let views = try viewBuilderChildren(syntax)
                guard views.count == 1, let root = views.first else {
                    let at = syntax.dropFirst().first.map { position(of: $0) } ?? function.position
                    throw failure(.unsupportedSyntax, at: at, item: "body must contain exactly one view", alternative: "wrap the views in a VStack")
                }
                function.body = [.returnValue(root, position: function.position)]
            } catch {
                function.body = []
            }
        }
    }

    private func viewBuilderChildren(_ syntax: CodeBlockItemListSyntax) throws -> [Expr] {
        try syntax.map { item in
            guard case .expr(let value) = item.item else {
                throw failure(.unsupportedSyntax, at: position(of: item), item: "statement in a view builder", alternative: "use only view expressions")
            }
            return try viewExpression(value)
        }
    }

    private func viewExpression(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            throw failure(.unsupportedMember, at: at, item: "view modifier \(member.declName.baseName.text)")
        }
        guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        let name = callee.baseName.text
        if lookup(name) != nil || globalFunctions[name] != nil || structs[name] != nil || enums[name] != nil {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) used as a view", alternative: "use Text or VStack")
        }
        switch name {
        case "Text":
            return try textView(call, at: at)
        case "VStack":
            return try verticalStack(call, at: at)
        default:
            throw failure(.unsupportedType, at: at, item: "view \(name)", alternative: "use Text or VStack")
        }
    }

    private func textView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil, call.trailingClosure == nil else {
            throw failure(.unsupportedMember, at: at, item: "Text arguments \(text(of: call.arguments))")
        }
        let value = argument.expression
        if let literal = value.as(StringLiteralExprSyntax.self) {
            if literal.segments.contains(where: { $0.as(ExpressionSegmentSyntax.self) != nil }) {
                throw failure(.unsupportedSyntax, at: at, item: "interpolation in Text", alternative: "build a String first and pass the variable")
            }
            return Expr(.view(.localizedText, [try expression(value, expected: .string)]), type: .view, position: at)
        }
        guard isPlainStringValue(value) else {
            throw failure(.unsupportedSyntax, at: at, item: "Text argument \(text(of: value))", alternative: "pass a string literal or a variable")
        }
        let string = try coerce(try expression(value, expected: .string), to: .string, syntax: value)
        return Expr(.view(.verbatimText, [string]), type: .view, position: at)
    }

    private func isPlainStringValue(_ value: ExprSyntax) -> Bool {
        if let call = value.as(FunctionCallExprSyntax.self) {
            return call.calledExpression.is(DeclReferenceExprSyntax.self) || call.calledExpression.is(MemberAccessExprSyntax.self)
        }
        return value.is(DeclReferenceExprSyntax.self) || value.is(MemberAccessExprSyntax.self)
    }

    private func verticalStack(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard call.arguments.isEmpty, call.additionalTrailingClosures.isEmpty, let closure = call.trailingClosure, closure.signature == nil else {
            throw failure(.unsupportedMember, at: at, item: "VStack arguments \(text(of: call.arguments))", alternative: "use VStack { ... }")
        }
        let children = try viewBuilderChildren(closure.statements)
        let list = Expr(.arrayLiteral(children), type: .array(.view), position: at)
        return Expr(.view(.verticalStack, [list]), type: .view, position: at)
    }
}
