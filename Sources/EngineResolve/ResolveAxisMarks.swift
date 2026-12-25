import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let axisMarksAPI = -68
let axisModifierNames: [String: Int] = ["chartXAxis": 0, "chartYAxis": 1]
let axisMarkPositions = ["automatic", "leading", "trailing", "top", "bottom"]
let axisMarkPartNames = ["AxisGridLine", "AxisTick", "AxisValueLabel"]
let automaticAxisMarkCount = -1
let maximumAxisMarkCount = 100
private var axisMarkListTypes: [(type: TypeRef, mode: Int)] { [(.int, 4), (.double, 5), (.string, 6), (.date, 7)] }

private enum AxisMarkValuesSpec {
    case automatic(Int)
    case dateStride(unit: Int, count: Int)
    case intStride(Int)
    case doubleStride(Double)
    case list([Expr], mode: Int)

    var mode: Int {
        switch self {
        case .automatic: 0
        case .dateStride: 1
        case .intStride: 2
        case .doubleStride: 3
        case .list(_, let mode): mode
        }
    }

    var countOrUnit: Int {
        switch self {
        case .automatic(let count): count
        case .dateStride(let unit, _): unit
        case .intStride, .doubleStride, .list: 0
        }
    }

    var strideInt: Int {
        switch self {
        case .dateStride(_, let count): count
        case .intStride(let step): step
        case .automatic, .doubleStride, .list: 0
        }
    }

    var strideDouble: Double {
        switch self {
        case .doubleStride(let step): step
        case .automatic, .dateStride, .intStride, .list: 0
        }
    }

    var listed: [Expr] {
        guard case .list(let values, _) = self else { return [] }
        return values
    }
}

private func axisMarksAlternative(_ name: String) -> String {
    "write .\(name) { AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { _ in AxisGridLine(); AxisTick(); AxisValueLabel() } } or use values: .stride(by: .month)"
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
        let values = try axisMarkValues(marks, name: name)
        let (parts, dateFormatCodes) = try axisMarkParts(marks, name: name)
        let intExpr = { (value: Int) in Expr(.integerLiteral(value, Double(value)), type: .int, position: at) }
        let formatArray = Expr(.arrayLiteral(dateFormatCodes.map(intExpr)), type: .array(.int), position: at)
        let arguments: [Expr?] = [
            receiver,
            intExpr(axis),
            intExpr(position),
            intExpr(values.countOrUnit),
            intExpr(parts),
            intExpr(values.mode),
            intExpr(values.strideInt),
            Expr(.floatLiteral(values.strideDouble), type: .double, position: at),
            formatArray,
        ]
        return Expr(.view(api: axisMarksAPI, arguments: arguments + values.listed), type: .view, position: at)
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

    private func axisMarkValues(_ marks: FunctionCallExprSyntax, name: String) throws -> AxisMarkValuesSpec {
        guard let argument = marks.arguments.first(where: { $0.label?.text == "values" }) else { return .automatic(automaticAxisMarkCount) }
        let value = argument.expression
        if let member = value.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.baseName.text == "automatic" {
            return .automatic(automaticAxisMarkCount)
        }
        if let call = value.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.base == nil, member.declName.baseName.text == "automatic", call.trailingClosure == nil,
           call.arguments.count == 1, let only = call.arguments.first, only.label?.text == "desiredCount",
           let literal = only.expression.as(IntegerLiteralExprSyntax.self), let count = Int(literal.literal.text.replacingOccurrences(of: "_", with: "")),
           (0...maximumAxisMarkCount).contains(count) {
            return .automatic(count)
        }
        if let call = value.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.base == nil, member.declName.baseName.text == "stride", call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty {
            return try axisStrideValues(call)
        }
        if let list = value.as(ArrayExprSyntax.self), (1...maximumAxisMarkCount).contains(list.elements.count) {
            return try axisListValues(list)
        }
        throw failure(
            .unsupportedMember,
            at: position(of: value),
            item: "AxisMarks values \(text(of: value))",
            alternative: "use .automatic, .automatic(desiredCount: 5), .stride(by: .month, count: 1), .stride(by: 10), or a written list of 1 to \(maximumAxisMarkCount) values, such as [0, 50, 100]"
        )
    }

    private func axisListValues(_ list: ArrayExprSyntax) throws -> AxisMarkValuesSpec {
        let firstVariable = solver.variableCount
        let resolved = try expression(ExprSyntax(list))
        guard case .arrayLiteral(let values) = resolved.kind, case .array(let element) = solver.shallow(resolved.type) else {
            throw ResolveAbort()
        }
        if solver.isLiteralVariable(element) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        let type = solver.shallow(element)
        guard let match = axisMarkListTypes.first(where: { $0.type == type }) else {
            if solver.isPoisoned(type) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: list),
                item: "AxisMarks values of type \(solver.describe(type))",
                alternative: "write a list of Int, Double, String or Date values that matches the axis, such as [0, 50, 100] or [\"Mon\", \"Fri\"]"
            )
        }
        for (value, item) in zip(values, list.elements) {
            if let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: position(of: item.expression), item: "view number \(text(of: item.expression)) is beyond the limit of 1e9")
            }
        }
        return .list(values, mode: match.mode)
    }

    private func axisStrideValues(_ call: FunctionCallExprSyntax) throws -> AxisMarkValuesSpec {
        let arguments = Array(call.arguments)
        let labels = arguments.map { $0.label?.text ?? "_" }
        guard labels == ["by"] || labels == ["by", "count"] else {
            throw failure(
                .unsupportedMember,
                at: position(of: call),
                item: "AxisMarks .stride(\(labels.joined(separator: ", ")))",
                alternative: "write .stride(by: .day), .stride(by: .month, count: 2), or .stride(by: 10)"
            )
        }
        let byExpr = arguments[0].expression
        if let member = byExpr.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base.map({ text(of: $0) == "Calendar.Component" && isFoundationDateName("Calendar") }) ?? true {
            let unit = try chartDateUnitIndex(byExpr)
            var count = 1
            if arguments.count == 2 {
                let countExpr = arguments[1].expression
                guard let literal = countExpr.as(IntegerLiteralExprSyntax.self),
                      let parsed = Int(literal.literal.text.replacingOccurrences(of: "_", with: "")),
                      (1...maximumAxisStrideCount).contains(parsed) else {
                    throw failure(
                        .unsupportedMember,
                        at: position(of: countExpr),
                        item: "AxisMarks stride count \(text(of: countExpr))",
                        alternative: "write a literal integer count from 1 to \(maximumAxisStrideCount)"
                    )
                }
                count = parsed
            }
            return .dateStride(unit: unit, count: count)
        }
        guard arguments.count == 1 else {
            throw failure(
                .unsupportedMember,
                at: position(of: arguments[1]),
                item: "count: on a numeric AxisMarks stride",
                alternative: "write .stride(by: 10) for numeric axes, or .stride(by: .day, count: 2) for dates"
            )
        }
        if let literal = byExpr.as(IntegerLiteralExprSyntax.self),
           let step = Int(literal.literal.text.replacingOccurrences(of: "_", with: "")),
           step > 0, Double(step) <= 1e9 {
            return .intStride(step)
        }
        if let literal = byExpr.as(FloatLiteralExprSyntax.self),
           let step = Double(literal.literal.text.replacingOccurrences(of: "_", with: "")),
           step.isFinite, step > 0, step <= 1e9 {
            return .doubleStride(step)
        }
        throw failure(
            .unsupportedMember,
            at: position(of: byExpr),
            item: "AxisMarks stride \(text(of: byExpr))",
            alternative: "write a positive literal stride (such as .stride(by: 2) or .stride(by: 0.5)) or a Calendar.Component (such as .stride(by: .day))"
        )
    }

    private func axisMarkParts(_ marks: FunctionCallExprSyntax, name: String) throws -> (parts: Int, dateFormatCodes: [Int]) {
        guard let content = marks.trailingClosure else {
            guard marks.additionalTrailingClosures.isEmpty else {
                throw failure(.unsupportedMember, at: position(of: marks), item: "AxisMarks closures", alternative: axisMarksAlternative(name))
            }
            return (0, [])
        }
        guard marks.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: marks), item: "AxisMarks closures", alternative: axisMarksAlternative(name))
        }
        if let signature = content.signature {
            guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
                  case .simpleInput(let names)? = signature.parameterClause, names.count == 1, names.first?.name.tokenKind == .wildcard else {
                throw failure(.unsupportedMember, at: position(of: content), item: "AxisMarks content that reads its AxisValue", alternative: axisMarksAlternative(name))
            }
        }
        var parts = 1 << axisMarkPartNames.count
        var last = -1
        var dateFormatCodes: [Int] = []
        for statement in content.statements {
            guard case .expr(let expression) = statement.item, let part = expression.as(FunctionCallExprSyntax.self),
                  part.trailingClosure == nil, part.additionalTrailingClosures.isEmpty,
                  let index = axisMarkPartNames.firstIndex(of: text(of: part.calledExpression)), index > last else {
                throw failure(.unsupportedMember, at: position(of: statement), item: "AxisMarks content \(text(of: statement))", alternative: "write AxisGridLine(), AxisTick() and AxisValueLabel(), in that order")
            }
            if index == 2, !part.arguments.isEmpty {
                dateFormatCodes = try axisValueLabelFormat(part)
            } else if !part.arguments.isEmpty {
                throw failure(.unsupportedMember, at: position(of: statement), item: "AxisMarks content \(text(of: statement))", alternative: "write AxisGridLine() and AxisTick() without arguments, or AxisValueLabel(format: .dateTime.month(.abbreviated))")
            }
            parts |= 1 << index
            last = index
        }
        return (parts, dateFormatCodes)
    }

    private func axisValueLabelFormat(_ call: FunctionCallExprSyntax) throws -> [Int] {
        guard call.arguments.count == 1, let only = call.arguments.first, only.label?.text == "format" else {
            throw failure(
                .unsupportedMember,
                at: position(of: call),
                item: "AxisValueLabel arguments \(text(of: call))",
                alternative: "write AxisValueLabel() or AxisValueLabel(format: .dateTime.month(.abbreviated))"
            )
        }
        let format = only.expression
        var root = format
        while let nested = root.as(FunctionCallExprSyntax.self), let member = nested.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
            root = base
        }
        let rootName = root.as(MemberAccessExprSyntax.self)?.declName.baseName.text
            ?? root.as(FunctionCallExprSyntax.self)?.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        guard rootName == "dateTime" else {
            throw failure(
                .unsupportedMember,
                at: position(of: format),
                item: "AxisValueLabel format \(text(of: format))",
                alternative: "write format: .dateTime.month(.abbreviated) or leave format: out"
            )
        }
        return try dateTimeCodes(format)
    }
}
