import EngineDiagnostics
import EngineIR
import SwiftSyntax

let dateTextAPI = -40
let datePickerAPI = -41
private let dateTextStyles = ["time", "date", "relative", "offset", "timer"]
private let datePickerComponentValues: [String: Int] = ["date": 1, "hourAndMinute": 2]
private let datePickerAlternative = "write DatePicker(\"Due\", selection: $date), with displayedComponents: .date or [.date, .hourAndMinute] and in: a range of dates"

extension Resolver {
    func isDateText(_ call: FunctionCallExprSyntax) -> Bool {
        call.arguments.count == 2 && call.arguments.first?.label == nil && Array(call.arguments)[1].label?.text == "style"
    }

    func dateText(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = Array(call.arguments)
        try requireFoundation("Text(_:style:)", at: at)
        guard call.trailingClosure == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "Text(_:style:) with a closure")
        }
        let date = try coerce(try expression(arguments[0].expression, expected: .date), to: .date, syntax: arguments[0].expression)
        guard let member = arguments[1].expression.as(MemberAccessExprSyntax.self), member.base == nil || member.base.map({ text(of: $0) }) == "Text.DateStyle",
              let style = dateTextStyles.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: position(of: arguments[1].expression), item: "Text date style \(text(of: arguments[1].expression))", alternative: "write .time, .date, .relative, .offset or .timer directly")
        }
        return Expr(.view(api: dateTextAPI, arguments: [date, integerConstant(style, at: at)]), type: .view, position: at)
    }

    func datePicker(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        try requireFoundation("DatePicker", at: at)
        var arguments = call.arguments.map { (label: $0.label?.text, syntax: $0.expression) }
        var labelViews: Expr?
        if let first = arguments.first, first.label == nil {
            if isTextValueSyntax(first.syntax) {
                throw failure(.unsupportedSyntax, at: position(of: first.syntax), item: "DatePicker with a Text title", alternative: "pass a string, or write the Text in label: { }")
            }
            labelViews = childrenList([try titleText(first.syntax, owner: "DatePicker", at: position(of: first.syntax))], at: at)
            arguments.removeFirst()
        }
        if let closure = call.trailingClosure {
            guard labelViews == nil, closure.signature == nil, call.additionalTrailingClosures.isEmpty else {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "DatePicker label", alternative: datePickerAlternative)
            }
            labelViews = childrenList(try viewBuilderChildren(closure.statements), at: at)
        } else if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "DatePicker(\(extra.label.text):)", alternative: datePickerAlternative)
        }
        guard let labelViews else {
            throw failure(.unsupportedSyntax, at: at, item: "DatePicker without a title", alternative: datePickerAlternative)
        }
        let order = ["selection", "in", "displayedComponents"]
        var last = -1
        var selection: Expr?
        var range: (lower: Expr?, upper: Expr?) = (nil, nil)
        var components = integerConstant(3, at: at)
        for argument in arguments {
            guard let label = argument.label, let index = order.firstIndex(of: label), index > last else {
                throw failure(.unsupportedMember, at: position(of: argument.syntax), item: "DatePicker(\(argument.label ?? "_"):)", alternative: datePickerAlternative)
            }
            last = index
            switch label {
            case "selection":
                let binding = try expression(argument.syntax, expected: .stateBox(.date))
                guard case .stateBox(let value) = solver.shallow(binding.type), solver.unify(value, .date) else {
                    if solver.isPoisoned(binding.type) { throw ResolveAbort() }
                    throw failure(.typeMismatch, at: position(of: argument.syntax), item: "DatePicker selection of type \(solver.describe(binding.type))", alternative: "bind a Date, as in $date")
                }
                selection = binding
            case "in":
                range = try dateRange(argument.syntax)
            default:
                components = try datePickerComponents(argument.syntax)
            }
        }
        guard let selection else {
            throw failure(.unsupportedSyntax, at: at, item: "DatePicker without selection:", alternative: datePickerAlternative)
        }
        nextPickerIdentity += 1
        guard let lower = range.lower, let upper = range.upper else {
            return datePickerNode(labelViews, selection, components, range, at: at)
        }
        let locals = LoopLocals(resolver: self, at: at)
        let label = locals.variable("", labelViews.type, mutable: false)
        let lowerBound = locals.variable("", .date, mutable: false)
        let upperBound = locals.variable("", .date, mutable: false)
        let result = locals.variable("", .view)
        let check = library(.checkDateRange, [locals.read(lowerBound), locals.read(upperBound)], .void, at: at)
        let node = datePickerNode(locals.read(label), selection, components, (locals.read(lowerBound), locals.read(upperBound)), at: at)
        return locals.value([
            .declare(label, labelViews), .declare(lowerBound, lower), .declare(upperBound, upper), .expression(check), locals.assign(result, node),
        ], result: result)
    }

    private func datePickerNode(_ labelViews: Expr, _ selection: Expr, _ components: Expr, _ range: (lower: Expr?, upper: Expr?), at: Int32) -> Expr {
        let zero = { self.retyped(Expr(.floatLiteral(0), type: .double, position: at), as: .date) }
        return Expr(.view(api: datePickerAPI, arguments: [
            labelViews,
            selection,
            components,
            boolConstant(range.lower != nil, at: at),
            range.lower ?? zero(),
            boolConstant(range.upper != nil, at: at),
            range.upper ?? zero(),
            integerConstant(nextPickerIdentity, at: at),
        ]), type: .view, position: at)
    }

    private func dateRange(_ syntax: ExprSyntax) throws -> (lower: Expr?, upper: Expr?) {
        let date = { (syntax: ExprSyntax) in try self.coerce(try self.expression(syntax, expected: .date), to: .date, syntax: syntax) }
        if let postfix = syntax.as(PostfixOperatorExprSyntax.self), postfix.operator.text == "..." {
            return (try date(postfix.expression), nil)
        }
        if let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "..." {
            return (nil, try date(prefix.expression))
        }
        if let sequence = syntax.as(SequenceExprSyntax.self) ?? parenthesizedSequence(syntax), case .binary("...", let left, let right, _) = try fold(sequence) {
            let lower = try coerceResolved(try resolveFolded(left, expected: .date), to: .date, at: position(of: syntax))
            let upper = try coerceResolved(try resolveFolded(right, expected: .date), to: .date, at: position(of: syntax))
            return (lower, upper)
        }
        throw failure(.unsupportedSyntax, at: position(of: syntax), item: "DatePicker range \(text(of: syntax))", alternative: "write a range of dates directly, as in in: Date()... or in: start...end")
    }

    private func datePickerComponents(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil || member.base.map({ text(of: $0) }) == "DatePickerComponents",
           let value = datePickerComponentValues[member.declName.baseName.text] {
            return integerConstant(value, at: at)
        }
        if let array = syntax.as(ArrayExprSyntax.self) {
            var value = 0
            for element in array.elements {
                guard let member = element.expression.as(MemberAccessExprSyntax.self), member.base == nil,
                      let part = datePickerComponentValues[member.declName.baseName.text] else {
                    throw failure(.unsupportedSyntax, at: position(of: element), item: "displayedComponents \(text(of: element.expression))", alternative: "use .date and .hourAndMinute")
                }
                value |= part
            }
            return integerConstant(value, at: at)
        }
        if let ternary = syntax.as(TernaryExprSyntax.self) {
            let condition = try coerce(try expression(ternary.condition, expected: .bool), to: .bool, syntax: ternary.condition)
            return Expr(.ternary(condition, try datePickerComponents(ternary.thenExpression), try datePickerComponents(ternary.elseExpression)), type: .int, position: at)
        }
        if let sequence = syntax.as(SequenceExprSyntax.self), case .ternary(let condition, let thenSyntax, .leaf(let otherwiseSyntax)) = try fold(sequence) {
            let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: at)
            return Expr(.ternary(test, try datePickerComponents(thenSyntax), try datePickerComponents(otherwiseSyntax)), type: .int, position: at)
        }
        throw failure(.unsupportedSyntax, at: at, item: "displayedComponents \(text(of: syntax))", alternative: "write .date, .hourAndMinute, [.date, .hourAndMinute] or a ternary of them")
    }
}
