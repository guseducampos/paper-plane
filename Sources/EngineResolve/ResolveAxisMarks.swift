import EngineDiagnostics
import EngineIR
import SwiftSyntax

let axisMarksAPI = -68
let axisModifierNames: [String: Int] = ["chartXAxis": 0, "chartYAxis": 1]
let axisMarkPositions = ["automatic", "leading", "trailing", "top", "bottom"]
let axisMarkPartNames = ["AxisGridLine", "AxisTick", "AxisValueLabel"]
let automaticAxisMarkCount = -1
let maximumAxisMarkCount = 100

private func axisMarksAlternative(_ name: String) -> String {
    "write .\(name) { AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { _ in AxisGridLine(); AxisTick(); AxisValueLabel() } }"
}

extension Resolver {
    func axisMarks(receiver: Expr, call: FunctionCallExprSyntax, name: String, axis: Int, at: Int32) throws -> Expr {
        guard call.arguments.isEmpty, call.additionalTrailingClosures.isEmpty, let content = call.trailingClosure, content.signature == nil else {
            throw failure(.unsupportedMember, at: at, item: "arguments of \(name)", alternative: axisMarksAlternative(name))
        }
        guard content.statements.count == 1, let only = content.statements.first, case .expr(let expression) = only.item,
              let marks = expression.as(FunctionCallExprSyntax.self), text(of: marks.calledExpression) == "AxisMarks" else {
            throw failure(.unsupportedMember, at: position(of: content), item: "\(name) content other than one AxisMarks", alternative: axisMarksAlternative(name))
        }
        let position = try axisMarkPosition(marks, name: name)
        let count = try axisMarkCount(marks, name: name)
        let parts = try axisMarkParts(marks, name: name)
        let numbers = [axis, position, count, parts].map { Expr(.integerLiteral($0, Double($0)), type: .int, position: at) }
        return Expr(.view(api: axisMarksAPI, arguments: [receiver] + numbers), type: .view, position: at)
    }

    private func axisMarkPosition(_ marks: FunctionCallExprSyntax, name: String) throws -> Int {
        let labels = marks.arguments.map { $0.label?.text ?? "_" }
        for argument in marks.arguments where !["position", "values"].contains(argument.label?.text ?? "_") {
            throw failure(.unsupportedMember, at: position(of: argument), item: "AxisMarks argument \(argument.label?.text ?? "_")", alternative: axisMarksAlternative(name))
        }
        guard labels == ["position", "values"] || labels == ["position"] || labels == ["values"] || labels.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: marks), item: "AxisMarks arguments \(labels.joined(separator: ", "))", alternative: axisMarksAlternative(name))
        }
        guard let argument = marks.arguments.first(where: { $0.label?.text == "position" }) else { return 0 }
        guard let member = argument.expression.as(MemberAccessExprSyntax.self), member.base == nil,
              let index = axisMarkPositions.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedMember, at: position(of: argument.expression), item: "AxisMarks position \(text(of: argument.expression))", alternative: "write .automatic, .leading, .trailing, .top or .bottom")
        }
        return index
    }

    private func axisMarkCount(_ marks: FunctionCallExprSyntax, name: String) throws -> Int {
        guard let argument = marks.arguments.first(where: { $0.label?.text == "values" }) else { return automaticAxisMarkCount }
        let value = argument.expression
        if let member = value.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.baseName.text == "automatic" {
            return automaticAxisMarkCount
        }
        guard let call = value.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              member.base == nil, member.declName.baseName.text == "automatic", call.trailingClosure == nil,
              call.arguments.count == 1, let only = call.arguments.first, only.label?.text == "desiredCount",
              let literal = only.expression.as(IntegerLiteralExprSyntax.self), let count = Int(literal.literal.text.replacingOccurrences(of: "_", with: "")),
              (0...maximumAxisMarkCount).contains(count) else {
            throw failure(.unsupportedMember, at: position(of: value), item: "AxisMarks values \(text(of: value))", alternative: "leave out values: for the automatic axis, which also spaces and labels dates, or write .automatic(desiredCount: 5) with a literal count from 0 to \(maximumAxisMarkCount)")
        }
        return count
    }

    private func axisMarkParts(_ marks: FunctionCallExprSyntax, name: String) throws -> Int {
        guard let content = marks.trailingClosure else {
            guard marks.additionalTrailingClosures.isEmpty else {
                throw failure(.unsupportedMember, at: position(of: marks), item: "AxisMarks closures", alternative: axisMarksAlternative(name))
            }
            return 0
        }
        guard marks.additionalTrailingClosures.isEmpty, let signature = content.signature, signature.attributes.isEmpty,
              signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
              case .simpleInput(let names)? = signature.parameterClause, names.count == 1, names.first?.name.tokenKind == .wildcard else {
            throw failure(.unsupportedMember, at: position(of: content), item: "AxisMarks content that reads its AxisValue", alternative: axisMarksAlternative(name))
        }
        var parts = 1 << axisMarkPartNames.count
        var last = -1
        for statement in content.statements {
            guard case .expr(let expression) = statement.item, let part = expression.as(FunctionCallExprSyntax.self),
                  part.arguments.isEmpty, part.trailingClosure == nil, part.additionalTrailingClosures.isEmpty,
                  let index = axisMarkPartNames.firstIndex(of: text(of: part.calledExpression)), index > last else {
                throw failure(.unsupportedMember, at: position(of: statement), item: "AxisMarks content \(text(of: statement))", alternative: "write AxisGridLine(), AxisTick() and AxisValueLabel(), without arguments, in that order")
            }
            parts |= 1 << index
            last = index
        }
        return parts
    }
}
