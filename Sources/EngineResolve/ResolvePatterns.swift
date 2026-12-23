import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func resolvePattern(_ syntax: PatternSyntax, type: TypeRef, isBinding: Bool) throws -> Pattern {
        switch syntax.as(PatternSyntaxEnum.self) {
        case .wildcardPattern:
            return .wildcard
        case .identifierPattern(let node):
            currentCasePosition = position(of: node)
            return .binding(try bindingVariable(node.identifier.text, type: type, isMutable: false))
        case .valueBindingPattern(let node):
            if node.bindingSpecifier.tokenKind == .keyword(.var) {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "var in a pattern", alternative: "bind with let and copy into a var")
            }
            return try resolvePattern(node.pattern, type: type, isBinding: true)
        case .expressionPattern(let node):
            return try expressionPattern(node.expression, type: type, isBinding: isBinding)
        default:
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "pattern \(text(of: syntax))")
        }
    }

    func boundNames(of pattern: Pattern, at position: Int32) throws -> Set<String> {
        var names: [String] = []
        collectBindings(of: pattern, into: &names)
        let unique = Set(names)
        if unique.count != names.count {
            throw failure(.ambiguous, at: position, item: "a pattern binds the same name twice")
        }
        return unique
    }

    private func collectBindings(of pattern: Pattern, into names: inout [String]) {
        switch pattern {
        case .binding(let variable):
            names.append(variable.name)
        case .enumCase(_, let payload):
            for subpattern in payload {
                collectBindings(of: subpattern, into: &names)
            }
        case .optionalSome(let wrapped):
            collectBindings(of: wrapped, into: &names)
        default:
            break
        }
    }

    func resolveCasePattern(
        _ syntax: PatternSyntax,
        type: TypeRef,
        sharing earlier: [String: Variable] = [:]
    ) throws -> (pattern: Pattern, bindings: [String: Variable]) {
        let outerPending = pendingPatternBindings
        let outerLabel = labelPatternBindings
        pendingPatternBindings = [:]
        labelPatternBindings = earlier
        defer {
            pendingPatternBindings = outerPending
            labelPatternBindings = outerLabel
        }
        let pattern = try resolvePattern(syntax, type: type, isBinding: false)
        return (pattern, pendingPatternBindings)
    }

    private func bindingVariable(_ name: String, type: TypeRef, isMutable: Bool) throws -> Variable {
        if let existing = pendingPatternBindings[name] ?? labelPatternBindings[name] {
            guard solver.unify(existing.type, type) else {
                throw failure(
                    .typeMismatch,
                    at: currentCasePosition,
                    item: "'\(name)' is bound to both \(solver.describe(existing.type)) and \(solver.describe(type))"
                )
            }
            return existing
        }
        let variable = Variable(name: name, isMutable: isMutable, type: type, owner: currentFunction)
        pendingPatternBindings[name] = variable
        return variable
    }

    private func expressionPattern(_ syntax: ExprSyntax, type: TypeRef, isBinding: Bool) throws -> Pattern {
        if case .optional(let wrapped) = solver.shallow(type), let pattern = try optionalPattern(syntax, wrapped: wrapped, isBinding: isBinding) {
            return pattern
        }
        switch syntax.as(ExprSyntaxEnum.self) {
        case .discardAssignmentExpr:
            return .wildcard
        case .patternExpr(let node):
            return try resolvePattern(node.pattern, type: type, isBinding: isBinding)
        case .declReferenceExpr(let node) where isBinding:
            currentCasePosition = position(of: node)
            return .binding(try bindingVariable(node.baseName.text, type: type, isMutable: false))
        case .memberAccessExpr(let node):
            if let casePattern = try enumCasePattern(node, arguments: nil, type: type, isBinding: isBinding) {
                return casePattern
            }
        case .functionCallExpr(let node):
            if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
               let casePattern = try enumCasePattern(member, arguments: node.arguments, type: type, isBinding: isBinding) {
                return casePattern
            }
        case .sequenceExpr:
            if let range = try rangeBounds(syntax) {
                let lower = try coerce(range.lower, to: type, syntax: syntax)
                let upper = try coerce(range.upper, to: type, syntax: syntax)
                if ![.int, .double, .string, .character].contains(solver.shallow(type)) {
                    throw failure(.unsupportedType, at: position(of: syntax), item: "range pattern on \(solver.describe(type))")
                }
                return .range(lower: lower, upper: upper, inclusive: range.inclusive)
            }
        default:
            break
        }
        if let wrapped = literalPromotedToOptional(syntax, type: type) {
            return .optionalSome(try expressionPattern(syntax, type: wrapped, isBinding: isBinding))
        }
        let value = try coerce(try expression(syntax, expected: type), to: type, syntax: syntax)
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .character, .substring:
            return .value(value)
        case .optional(let wrapped) where [.int, .double, .bool, .string, .character, .substring].contains(solver.shallow(wrapped)):
            return .value(value)
        default:
            throw failure(.unsupportedType, at: position(of: syntax), item: "expression pattern on \(solver.describe(type))")
        }
    }

    private func literalPromotedToOptional(_ syntax: ExprSyntax, type: TypeRef) -> TypeRef? {
        guard case .optional(let wrapped) = solver.shallow(type), [.int, .double, .bool, .string, .character, .substring].contains(solver.shallow(wrapped)) else { return nil }
        let isLiteral = syntax.is(BooleanLiteralExprSyntax.self) || syntax.is(IntegerLiteralExprSyntax.self)
            || syntax.is(FloatLiteralExprSyntax.self) || syntax.is(StringLiteralExprSyntax.self)
        return isLiteral ? wrapped : nil
    }

    private func optionalPattern(_ syntax: ExprSyntax, wrapped: TypeRef, isBinding: Bool) throws -> Pattern? {
        switch syntax.as(ExprSyntaxEnum.self) {
        case .nilLiteralExpr:
            return .optionalNone
        case .optionalChainingExpr(let node):
            return .optionalSome(try expressionPattern(node.expression, type: wrapped, isBinding: isBinding))
        case .memberAccessExpr(let node) where isOptionalMember(node):
            switch node.declName.baseName.text {
            case "none": return .optionalNone
            case "some": return .optionalSome(.wildcard)
            default: break
            }
        case .functionCallExpr(let node):
            if let member = node.calledExpression.as(MemberAccessExprSyntax.self), isOptionalMember(member), member.declName.baseName.text == "some" {
                guard node.arguments.count == 1, let argument = node.arguments.first, argument.label == nil,
                      node.trailingClosure == nil, node.additionalTrailingClosures.isEmpty else {
                    throw failure(.wrongArguments, at: position(of: node), item: "Optional.some takes one unlabeled pattern")
                }
                return .optionalSome(try expressionPattern(argument.expression, type: wrapped, isBinding: isBinding))
            }
        default:
            break
        }
        if case .enumeration = solver.shallow(wrapped), syntax.is(MemberAccessExprSyntax.self) || syntax.is(FunctionCallExprSyntax.self) {
            return .optionalSome(try expressionPattern(syntax, type: wrapped, isBinding: isBinding))
        }
        return nil
    }

    private func isOptionalMember(_ node: MemberAccessExprSyntax) -> Bool {
        guard let base = node.base else { return true }
        return base.as(DeclReferenceExprSyntax.self)?.baseName.text == "Optional"
    }

    private func names(_ enumeration: EnumDecl, as name: String) -> Bool {
        guard case .enumeration(let found)? = nominalType(named: name) else { return false }
        return found === enumeration
    }

    private func enumCasePattern(
        _ node: MemberAccessExprSyntax,
        arguments: LabeledExprListSyntax?,
        type: TypeRef,
        isBinding: Bool
    ) throws -> Pattern? {
        guard case .enumeration(let enumeration) = solver.shallow(type) else { return nil }
        let at = position(of: node.declName)
        let name = node.declName.baseName.text
        if let base = node.base, !base.is(DeclReferenceExprSyntax.self) {
            guard let owner = try typeReference(base) else { return nil }
            guard case .enumeration(let named) = solver.shallow(owner), named === enumeration else {
                throw failure(.typeMismatch, at: at, item: "pattern \(text(of: base)).\(name) does not match \(enumeration.name)")
            }
        }
        if let base = node.base?.as(DeclReferenceExprSyntax.self), base.baseName.text != enumeration.name, !names(enumeration, as: base.baseName.text) {
            throw failure(.typeMismatch, at: at, item: "pattern \(base.baseName.text).\(name) does not match \(enumeration.name)")
        }
        guard let enumCase = enumeration.cases.first(where: { $0.name == name }) else {
            throw failure(.unknownName, at: at, item: "\(enumeration.name).\(name)")
        }
        guard let arguments else {
            let payload = enumCase.payload.map { _ in Pattern.wildcard }
            return .enumCase(enumCase.index, payload)
        }
        guard arguments.count == enumCase.payload.count else {
            throw failure(.wrongArguments, at: at, item: "\(enumeration.name).\(name) has \(enumCase.payload.count) associated values")
        }
        var payload: [Pattern] = []
        for (argument, field) in zip(arguments, enumCase.payload) {
            if let label = argument.label?.text, label != field.label {
                throw failure(.wrongArguments, at: position(of: argument), item: "pattern label \(label) does not match \(enumeration.name).\(name)")
            }
            payload.append(try expressionPattern(argument.expression, type: field.type, isBinding: isBinding))
        }
        return .enumCase(enumCase.index, payload)
    }
}
