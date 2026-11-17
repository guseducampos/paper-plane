import Foundation
import EngineDiagnostics
import EngineIR
import SwiftParser
import SwiftSyntax

extension Resolver {
    func libraryMethodReference(_ syntax: ExprSyntax, expected: TypeRef?) -> ExprSyntax? {
        guard let expected, case .function(let parameters, _) = solver.shallow(expected),
              let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base,
              let root = pureChainRoot(base), isLibraryTypeName(root) else {
            return nil
        }
        let name = member.declName.baseName.text
        let labels: [String?]
        if let argumentNames = member.declName.argumentNames {
            labels = argumentNames.arguments.map { $0.name.text == "_" ? nil : $0.name.text }
            guard labels.count == parameters.count else { return nil }
        } else {
            labels = Array(repeating: nil, count: parameters.count)
        }
        let arguments = labels.enumerated().map { index, label in label.map { "\($0): $\(index)" } ?? "$\(index)" }.joined(separator: ", ")
        let callee = name == "init" ? text(of: base) : "\(text(of: base)).\(name)"
        let padding = String(repeating: " ", count: Int(position(of: syntax)))
        let parsed = Parser.parse(source: padding + "{ \(callee)(\(arguments)) }")
        guard case .expr(let expression)? = parsed.statements.first?.item, expression.is(ClosureExprSyntax.self) else { return nil }
        return expression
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
        guard let first = name.unicodeScalars.first, CharacterSet.uppercaseLetters.contains(first) else { return false }
        return nominalType(named: name) == nil && lookup(name) == nil
    }
}
