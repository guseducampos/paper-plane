import Foundation
import EngineDiagnostics
import EngineIR
import SwiftParser
import SwiftSyntax

private let basesWithTheSameValueOnEveryRead: Set<String> = ["Calendar.current"]

extension Resolver {
    func libraryMethodReference(_ syntax: ExprSyntax, expected: TypeRef?) throws -> ExprSyntax? {
        guard let expected, case .function(let parameters, _) = solver.shallow(expected),
              let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base,
              let root = pureChainRoot(base), isLibraryTypeName(root) else {
            return nil
        }
        let name = member.declName.baseName.text
        try requireBaseEvaluatedOnce(base, member: name, at: position(of: syntax))
        let labels: [String?]
        if let argumentNames = member.declName.argumentNames {
            labels = argumentNames.arguments.map { $0.name.text == "_" ? nil : $0.name.text }
            guard labels.count == parameters.count else { return nil }
        } else {
            labels = Array(repeating: nil, count: parameters.count)
        }
        let arguments = labels.enumerated().map { index, label in label.map { "\($0): $\(index)" } ?? "$\(index)" }.joined(separator: ", ")
        let callee = name == "init" ? text(of: base) : "\(text(of: base)).\(name)"
        let parsed = Parser.parse(source: "{ \(callee)(\(arguments)) }")
        guard case .expr(let expression)? = parsed.statements.first?.item, expression.is(ClosureExprSyntax.self) else { return nil }
        return expression
    }

    private func requireBaseEvaluatedOnce(_ base: ExprSyntax, member: String, at: Int32) throws {
        if base.is(DeclReferenceExprSyntax.self) { return }
        let written = text(of: base)
        if basesWithTheSameValueOnEveryRead.contains(written) { return }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "method reference \(written).\(member), whose base Swift reads once when the reference is formed",
            alternative: "read the base into a let first, as in let base = \(written), then pass { base.\(member)($0) }"
        )
    }

    private func pureChainRoot(_ syntax: ExprSyntax) -> String? {
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            return reference.baseName.text
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil, let base = member.base {
            return pureChainRoot(base)
        }
        return nil
    }

    private func isLibraryTypeName(_ name: String) -> Bool {
        guard name != "Self", let first = name.unicodeScalars.first, CharacterSet.uppercaseLetters.contains(first) else { return false }
        return nominalType(named: name) == nil && lookup(name) == nil
    }
}
