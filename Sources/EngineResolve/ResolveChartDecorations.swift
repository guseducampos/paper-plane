import EngineDiagnostics
import EngineIR
import SwiftSyntax

let chartDecorationAPI = -67
let chartDecorationNames: [String: Int] = ["chartBackground": 0, "chartOverlay": 1]

extension Resolver {
    func chartDecoration(receiver base: Expr, call: FunctionCallExprSyntax, name: String, side: Int, at: Int32) throws -> Expr {
        let alternative = "write .\(name) { _ in Text(\"Label\") }"
        guard call.arguments.isEmpty, call.additionalTrailingClosures.isEmpty, let content = call.trailingClosure else {
            throw failure(.unsupportedMember, at: at, item: "arguments of \(name)", alternative: alternative)
        }
        guard let signature = content.signature, signature.attributes.isEmpty, signature.capture == nil,
              signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, let only = names.first else {
            throw failure(.unsupportedMember, at: position(of: content), item: "\(name) content without a parameter", alternative: alternative)
        }
        guard only.name.tokenKind == .wildcard else {
            throw failure(.unsupportedMember, at: position(of: only), item: "the ChartProxy of \(name)", alternative: alternative)
        }
        let children = try viewBuilderChildren(content.statements)
        let sideValue = Expr(.integerLiteral(side, Double(side)), type: .int, position: at)
        return Expr(.view(api: chartDecorationAPI, arguments: [base, sideValue, childrenList(children, at: at)]), type: .view, position: at)
    }
}

let chartScaleDomainAPI = -70
let chartScaleNames: [String: Int] = ["chartXScale": 0, "chartYScale": 1]

extension Resolver {
    func isChartScaleDomain(_ call: FunctionCallExprSyntax) -> Bool {
        call.trailingClosure == nil && call.arguments.count == 1 && call.arguments.first?.label?.text == "domain"
    }

    func chartScaleDomain(receiver base: Expr, call: FunctionCallExprSyntax, name: String, axis: Int, at: Int32) throws -> Expr {
        let alternative = "write .\(name)(domain: lower...upper) with numbers or dates, as in .\(name)(domain: 0...100)"
        guard let argument = call.arguments.first,
              let range = argument.expression.as(SequenceExprSyntax.self) ?? parenthesizedSequence(argument.expression),
              case .binary("...", _, _, _) = try fold(range) else {
            throw failure(.unsupportedMember, at: at, item: "\(name)(domain:) with a domain that is not written as lower...upper", alternative: alternative)
        }
        guard let bound = [ChartDomainBound.int, .double, .date].first(where: { probeRange(range, of: $0.type) }) else {
            throw failure(.unsupportedType, at: position(of: range), item: "\(name) domain \(text(of: range)) that is not a range of Int, Double or Date", alternative: alternative)
        }
        let domain = try closedRangeNode(range, of: bound.type)
        let integer = { (value: Int) in Expr(.integerLiteral(value, Double(value)), type: .int, position: at) }
        return Expr(.view(api: chartScaleDomainAPI, arguments: [base, integer(axis), integer(bound.rawValue), domain]), type: .view, position: at)
    }
}

enum ChartDomainBound: Int {
    case double
    case int
    case date

    var type: TypeRef {
        switch self {
        case .double: .double
        case .int: .int
        case .date: .date
        }
    }
}

let chartSelectionAPI = -71
let chartSelectionNames: [String: Int] = ["chartXSelection": 0, "chartYSelection": 1]

extension Resolver {
    func isChartValueSelection(_ call: FunctionCallExprSyntax) -> Bool {
        call.trailingClosure == nil && call.arguments.count == 1 && call.arguments.first?.label?.text == "value"
    }

    func chartSelection(receiver base: Expr, call: FunctionCallExprSyntax, name: String, axis: Int, at: Int32) throws -> Expr {
        let alternative = "write .\(name)(value: $selection) with an @State var selection: Int?, Double? or Date?"
        guard let argument = call.arguments.first else {
            throw failure(.unsupportedMember, at: at, item: "arguments of \(name)", alternative: alternative)
        }
        let binding = try expression(argument.expression)
        guard case .stateBox(let value) = solver.shallow(binding.type) else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: position(of: argument.expression), item: "\(name) selection of type \(solver.describe(binding.type))", alternative: alternative)
        }
        let resolved = solver.shallow(value).resolvedOptional(using: solver)
        guard [TypeRef.optional(.int), .optional(.double), .optional(.date)].contains(resolved) else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: position(of: argument.expression), item: "\(name) selection of type \(solver.describe(binding.type))", alternative: alternative)
        }
        let axisValue = Expr(.integerLiteral(axis, Double(axis)), type: .int, position: at)
        let isDate = resolved == .optional(.date) ? 1 : 0
        let dateFlag = Expr(.integerLiteral(isDate, Double(isDate)), type: .int, position: at)
        return Expr(.view(api: chartSelectionAPI, arguments: [base, axisValue, binding, dateFlag]), type: .view, position: at)
    }
}

private extension TypeRef {
    func resolvedOptional(using solver: TypeSolver) -> TypeRef {
        guard case .optional(let wrapped) = self else { return self }
        return .optional(solver.shallow(wrapped))
    }
}
