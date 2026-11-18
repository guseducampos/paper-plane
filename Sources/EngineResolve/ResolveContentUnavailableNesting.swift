import SwiftSyntax

private final class NamedDeclarationIndex: SyntaxVisitor {
    var declarations: [String: [Syntax]] = [:]

    init() {
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        declarations[node.name.text, default: []].append(Syntax(node))
        return .visitChildren
    }

    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        declarations[node.name.text, default: []].append(Syntax(node))
        return .visitChildren
    }

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        declarations[node.name.text, default: []].append(Syntax(node))
        return .visitChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        declarations[node.name.text, default: []].append(Syntax(node))
        return .visitChildren
    }

    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        for binding in node.bindings {
            if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text {
                declarations[name, default: []].append(Syntax(binding))
            }
        }
        return .visitChildren
    }
}

private final class ReferenceCollector: SyntaxVisitor {
    var names: Set<String> = []
    var holdsContentUnavailableView = false

    init() {
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        if node.baseName.text == "ContentUnavailableView" {
            holdsContentUnavailableView = true
        }
        names.insert(node.baseName.text)
        return .visitChildren
    }

    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        names.insert(node.name.text)
        return .visitChildren
    }
}

extension Resolver {
    func indexNamedDeclarations(_ tree: SourceFileSyntax) {
        let index = NamedDeclarationIndex()
        index.walk(tree)
        namedDeclarations = index.declarations
    }

    func reachesAnotherContentUnavailableView(from call: FunctionCallExprSyntax) -> Bool {
        var pending: [Syntax] = [Syntax(call.arguments)] + ([call.trailingClosure].compactMap { $0.map(Syntax.init) })
            + call.additionalTrailingClosures.map { Syntax($0) }
        var visited: Set<SyntaxIdentifier> = []
        while let next = pending.popLast() {
            guard visited.insert(next.id).inserted, visited.count <= 2_000 else { continue }
            let collector = ReferenceCollector()
            collector.walk(next)
            if collector.holdsContentUnavailableView { return true }
            for name in collector.names {
                pending += namedDeclarations[name] ?? []
            }
        }
        return visited.count > 2_000
    }
}
