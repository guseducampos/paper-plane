import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let dateTimeFields = ["era", "year", "quarter", "month", "week", "day", "weekday", "hour", "minute", "second"]
private let dateTimeOptions: [String: [String]] = [
    "era": ["abbreviated", "wide", "narrow"],
    "year": ["defaultDigits", "twoDigits"],
    "quarter": ["abbreviated", "oneDigit", "twoDigits", "wide", "narrow"],
    "month": ["abbreviated", "defaultDigits", "twoDigits", "wide", "narrow"],
    "week": ["defaultDigits", "twoDigits", "weekOfMonth"],
    "day": ["defaultDigits", "twoDigits", "ordinalOfDayInMonth"],
    "weekday": ["abbreviated", "wide", "narrow", "short", "oneDigit", "twoDigits"],
    "hour": [],
    "minute": ["defaultDigits", "twoDigits"],
    "second": ["defaultDigits", "twoDigits"],
]
private let fieldOptionCount = 16
private let formatAlternative = "write formatted(), formatted(date: .abbreviated, time: .shortened), formatted(.dateTime.day().month().year()), formatted(.relative(presentation: .named)) or formatted(.iso8601)"

extension Resolver {
    func dateFormatted(base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels = callArguments.items.map(\.label)
        switch labels {
        case []:
            return library(.dateFormatted, [base], .string, at: at)
        case ["date", "time"]:
            let dateStyle = try styleIndex(callArguments.items[0], .enumeration(dates.dateStyle))
            let timeStyle = try styleIndex(callArguments.items[1], .enumeration(dates.timeStyle))
            return library(.dateFormattedStyles, [base, dateStyle, timeStyle], .string, at: at)
        case [nil]:
            return try formattedWithStyle(base: base, callArguments.items[0].value, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "formatted(\(labelList(callArguments)))", alternative: formatAlternative)
        }
    }

    private func styleIndex(_ argument: CallArgument, _ type: TypeRef) throws -> Expr {
        let value = try coerce(try expression(argument.value, expected: type), to: type, syntax: argument.value)
        return retyped(value, as: .int)
    }

    func formattedWithStyle(base: Expr, _ syntax: ExprSyntax, at: Int32) throws -> Expr {
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.baseName.text == "iso8601" {
            return library(.dateFormattedISO8601, [base], .string, at: at)
        }
        if let call = syntax.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.base == nil, member.declName.baseName.text == "relative" {
            return try relativeFormat(base: base, call, at: at)
        }
        let codes = try dateTimeCodes(syntax)
        let array = Expr(.arrayLiteral(codes.map { integerConstant($0, at: at) }), type: .array(.int), position: at)
        return library(.dateFormattedFields, [base, array], .string, at: at)
    }

    private func relativeFormat(base: Expr, _ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let labels = call.arguments.map { $0.label?.text }
        guard call.trailingClosure == nil, labels == ["presentation"] || labels == ["presentation", "unitsStyle"] else {
            throw failure(.unsupportedMember, at: position(of: call), item: "relative(\(labels.map { "\($0 ?? "_"):" }.joined()))", alternative: "write .relative(presentation: .named) or .relative(presentation: .numeric, unitsStyle: .wide)")
        }
        let arguments = Array(call.arguments)
        let presentation = try literalOption(arguments[0].expression, among: ["numeric", "named"], owner: "presentation")
        let units = arguments.count == 2 ? try literalOption(arguments[1].expression, among: ["wide", "abbreviated", "narrow", "spellOut"], owner: "unitsStyle") : 0
        return library(.dateFormattedRelative, [base, integerConstant(presentation, at: at), integerConstant(units, at: at)], .string, at: at)
    }

    private func literalOption(_ syntax: ExprSyntax, among names: [String], owner: String) throws -> Int {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil,
              let index = names.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "\(owner) \(text(of: syntax))", alternative: "write one of \(names.map { "." + $0 }.joined(separator: ", ")) directly")
        }
        return index
    }

    private func dateTimeCodes(_ syntax: ExprSyntax) throws -> [Int] {
        var calls: [FunctionCallExprSyntax] = []
        var current = syntax
        while let call = current.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self), let base = member.base {
            calls.insert(call, at: 0)
            current = base
        }
        guard let root = current.as(MemberAccessExprSyntax.self), root.declName.baseName.text == "dateTime", root.declName.argumentNames == nil,
              root.base == nil || root.base.map({ text(of: $0) }) == "Date.FormatStyle" else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "date format \(text(of: syntax))", alternative: formatAlternative)
        }
        return try calls.map { call in
            guard let member = call.calledExpression.as(MemberAccessExprSyntax.self), call.trailingClosure == nil,
                  let field = dateTimeFields.firstIndex(of: member.declName.baseName.text), let options = dateTimeOptions[member.declName.baseName.text] else {
                throw failure(.unsupportedMember, at: position(of: call), item: "date format field \(text(of: call.calledExpression))", alternative: "use \(dateTimeFields.map { "." + $0 + "()" }.joined(separator: ", "))")
            }
            guard let argument = call.arguments.first else { return field * fieldOptionCount }
            guard call.arguments.count == 1, argument.label == nil, !options.isEmpty else {
                throw failure(.unsupportedMember, at: position(of: call), item: "date format field \(text(of: call))", alternative: "leave out the argument")
            }
            return field * fieldOptionCount + (try literalOption(argument.expression, among: options, owner: member.declName.baseName.text))
        }
    }

    func calendarMethod(_ name: String, calendar: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels = callArguments.items.map(\.label)
        let componentType = TypeRef.enumeration(dates.component)
        let componentsType = TypeRef.structure(dates.components)
        func argument(_ index: Int, _ type: TypeRef) throws -> Expr {
            try coerce(try expression(callArguments.items[index].value, expected: type), to: type, syntax: callArguments.items[index].value)
        }
        func component(_ index: Int) throws -> Expr {
            retyped(try argument(index, componentType), as: .int)
        }
        switch (name, labels) {
        case ("date", ["byAdding", "value", "to"]):
            let value = try argument(1, .int)
            return library(.calendarByAdding, [calendar, try component(0), value, try argument(2, .date)], .optional(.date), at: at)
        case ("date", ["byAdding", "to"]):
            return library(.calendarByAddingComponents, [calendar, try argument(0, componentsType), try argument(1, .date)], .optional(.date), at: at)
        case ("date", ["from"]):
            return library(.calendarDateFromComponents, [calendar, try argument(0, componentsType)], .optional(.date), at: at)
        case ("startOfDay", ["for"]):
            return library(.calendarStartOfDay, [calendar, try argument(0, .date)], .date, at: at)
        case ("isDateInToday", [nil]), ("isDateInYesterday", [nil]), ("isDateInTomorrow", [nil]), ("isDateInWeekend", [nil]):
            let kind = ["isDateInToday", "isDateInYesterday", "isDateInTomorrow", "isDateInWeekend"].firstIndex(of: name) ?? 0
            return library(.calendarIsDateIn, [calendar, integerConstant(kind, at: at), try argument(0, .date)], .bool, at: at)
        case ("isDate", [nil, "inSameDayAs"]):
            return library(.calendarIsSameDay, [calendar, try argument(0, .date), try argument(1, .date)], .bool, at: at)
        case ("isDate", [nil, "equalTo", "toGranularity"]):
            return library(.calendarIsEqualTo, [calendar, try argument(0, .date), try argument(1, .date), try component(2)], .bool, at: at)
        case ("component", [nil, "from"]):
            return library(.calendarComponent, [calendar, try component(0), try argument(1, .date)], .int, at: at)
        case ("dateComponents", [nil, "from"]):
            let set = asArray(try argument(0, setType(of: componentType)), element: componentType)
            return library(.calendarComponentsOf, [calendar, try argument(1, .date), set], componentsType, at: at)
        case ("dateComponents", [nil, "from", "to"]):
            let set = asArray(try argument(0, setType(of: componentType)), element: componentType)
            return library(.calendarComponentsBetween, [calendar, try argument(1, .date), try argument(2, .date), set], componentsType, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Calendar.\(name)(\(labelList(callArguments)))", alternative: calendarAlternative)
        }
    }

    func timeZoneMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        throw failure(
            .unsupportedMember, at: at, item: "TimeZone.\(name), which could tell a program the host's time zone",
            alternative: "keep the identifier you passed to TimeZone(identifier:) in a String, or format a date to show the time in the zone"
        )
    }
}
