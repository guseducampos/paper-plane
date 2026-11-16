import EngineDiagnostics
import SwiftSyntax

indirect enum FoldedExpr {
    case leaf(ExprSyntax)
    case binary(String, FoldedExpr, FoldedExpr, position: Int32)
    case ternary(FoldedExpr, ExprSyntax, FoldedExpr)
    case assignment(String, target: FoldedExpr, value: FoldedExpr, position: Int32)

    func position(using resolver: Resolver) -> Int32 {
        switch self {
        case .leaf(let syntax): resolver.position(of: syntax)
        case .binary(_, let left, _, _): left.position(using: resolver)
        case .ternary(let condition, _, _): condition.position(using: resolver)
        case .assignment(_, let target, _, _): target.position(using: resolver)
        }
    }
}

enum OperatorPrecedence: Int {
    case assignment = 1
    case ternary
    case disjunction
    case conjunction
    case comparison
    case nilCoalescing
    case casting
    case rangeFormation
    case addition
    case multiplication
}

private enum Associativity {
    case left
    case right
    case none
}

private enum SequenceOperator {
    case named(String, Int32)
    case assign(Int32)
    case ternary(ExprSyntax)
}

private let operatorTable: [String: (OperatorPrecedence, Associativity)] = [
    "*": (.multiplication, .left), "/": (.multiplication, .left), "%": (.multiplication, .left),
    "+": (.addition, .left), "-": (.addition, .left),
    "..<": (.rangeFormation, .none), "...": (.rangeFormation, .none),
    "??": (.nilCoalescing, .right),
    "as": (.casting, .left), "as?": (.casting, .left), "as!": (.casting, .left), "is": (.casting, .left),
    "==": (.comparison, .none), "!=": (.comparison, .none),
    "===": (.comparison, .none), "!==": (.comparison, .none),
    "<": (.comparison, .none), "<=": (.comparison, .none),
    ">": (.comparison, .none), ">=": (.comparison, .none),
    "&&": (.conjunction, .left), "||": (.disjunction, .left),
    "+=": (.assignment, .right), "-=": (.assignment, .right), "*=": (.assignment, .right),
    "/=": (.assignment, .right), "%=": (.assignment, .right),
]

private let maximumSequenceElements = 1024

extension Resolver {
    func isAssignment(_ value: ExprSyntax) -> Bool {
        guard let sequence = value.as(SequenceExprSyntax.self) else { return false }
        return sequence.elements.contains { element in
            if element.is(AssignmentExprSyntax.self) { return true }
            if let binary = element.as(BinaryOperatorExprSyntax.self) {
                return compoundOperators[binary.operator.text] != nil
            }
            return false
        }
    }

    func fold(_ sequence: SequenceExprSyntax) throws -> FoldedExpr {
        guard sequence.elements.count <= maximumSequenceElements else {
            throw failure(.unsupportedSyntax, at: position(of: sequence), item: "expression is too long")
        }
        var operands: [ExprSyntax] = []
        var operators: [SequenceOperator] = []
        for (index, element) in sequence.elements.enumerated() {
            if index.isMultiple(of: 2) {
                operands.append(element)
            } else {
                operators.append(try sequenceOperator(element))
            }
        }
        var cursor = 0
        let folded = try climb(operands, operators, cursor: &cursor, minimum: OperatorPrecedence.assignment.rawValue)
        guard cursor == operators.count else {
            throw failure(.unsupportedSyntax, at: position(of: sequence), item: "operator sequence \(text(of: sequence))")
        }
        return folded
    }

    private func sequenceOperator(_ element: ExprSyntax) throws -> SequenceOperator {
        switch element.as(ExprSyntaxEnum.self) {
        case .binaryOperatorExpr(let node):
            return .named(node.operator.text, position(of: node))
        case .assignmentExpr(let node):
            return .assign(position(of: node))
        case .unresolvedTernaryExpr(let node):
            return .ternary(node.thenExpression)
        case .unresolvedAsExpr(let node):
            return .named("as" + (node.questionOrExclamationMark?.text ?? ""), position(of: node))
        case .unresolvedIsExpr(let node):
            return .named("is", position(of: node))
        default:
            throw failure(.unsupportedSyntax, at: position(of: element), item: "operator \(text(of: element))")
        }
    }

    private func precedence(of entry: SequenceOperator) throws -> (OperatorPrecedence, Associativity) {
        switch entry {
        case .assign:
            return (.assignment, .right)
        case .ternary:
            return (.ternary, .right)
        case .named(let name, let at):
            guard let found = operatorTable[name] else {
                throw failure(.unsupportedSyntax, at: at, item: "operator \(name)")
            }
            return found
        }
    }

    private func climb(
        _ operands: [ExprSyntax],
        _ operators: [SequenceOperator],
        cursor: inout Int,
        minimum: Int
    ) throws -> FoldedExpr {
        var left = FoldedExpr.leaf(operands[cursor])
        while cursor < operators.count {
            let entry = operators[cursor]
            let (level, associativity) = try precedence(of: entry)
            guard level.rawValue >= minimum else { break }
            cursor += 1
            let next = associativity == .right ? level.rawValue : level.rawValue + 1
            let right = try climb(operands, operators, cursor: &cursor, minimum: next)
            switch entry {
            case .assign(let at):
                left = .assignment("=", target: left, value: right, position: at)
            case .ternary(let then):
                left = .ternary(left, then, right)
            case .named(let name, let at):
                left = level == .assignment
                    ? .assignment(name, target: left, value: right, position: at)
                    : .binary(name, left, right, position: at)
            }
            if associativity == .none, cursor < operators.count {
                let (following, _) = try precedence(of: operators[cursor])
                if following == level {
                    throw failure(.unsupportedSyntax, at: position(of: operands[cursor]), item: "chained non-associative operators")
                }
            }
        }
        return left
    }

    func text(of folded: FoldedExpr) -> String {
        switch folded {
        case .leaf(let syntax): text(of: syntax)
        case .binary(let name, let left, let right, _): "\(text(of: left)) \(name) \(text(of: right))"
        case .ternary(let condition, let then, let otherwise): "\(text(of: condition)) ? \(text(of: then)) : \(text(of: otherwise))"
        case .assignment(let name, let target, let value, _): "\(text(of: target)) \(name) \(text(of: value))"
        }
    }
}
