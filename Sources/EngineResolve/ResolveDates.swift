import EngineDiagnostics
import EngineIR
import SwiftSyntax

let dateTypeName = "Date"
let calendarComponentNames = [
    "era", "year", "month", "day", "hour", "minute", "second", "nanosecond", "weekday", "weekdayOrdinal", "quarter", "weekOfMonth", "weekOfYear",
    "yearForWeekOfYear",
]
let calendarIdentifierNames = [
    "gregorian", "iso8601", "buddhist", "chinese", "coptic", "hebrew", "indian", "islamic", "islamicCivil", "japanese", "persian", "republicOfChina",
]
private let dateStyleNames = ["omitted", "numeric", "abbreviated", "long", "complete"]
private let timeStyleNames = ["omitted", "shortened", "standard", "complete"]
private let dateMemberAlternative = "use Date(), Date(timeIntervalSince1970:), timeIntervalSince(_:), addingTimeInterval(_:), comparisons, or formatted(...)"
let calendarAlternative = "use date(byAdding:value:to:), startOfDay(for:), isDateInToday(_:), isDate(_:inSameDayAs:), component(_:from:), dateComponents(_:from:) or date(from:)"
let foundationDateTypeNames: Set<String> = [dateTypeName, "TimeInterval", "Calendar", "TimeZone", "DateComponents"]

final class FoundationDateTypes {
    let timeZone: StructDecl
    let calendar: StructDecl
    let components: StructDecl
    let component: EnumDecl
    let identifier: EnumDecl
    let dateStyle: EnumDecl
    let timeStyle: EnumDecl

    init() {
        timeZone = StructDecl(name: "TimeZone")
        timeZone.fields = [StructField(name: " identifier", isMutable: false, type: .string, hasDefault: false)]
        calendar = StructDecl(name: "Calendar")
        calendar.fields = [
            StructField(name: " identifier", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "timeZone", isMutable: true, type: .structure(timeZone), hasDefault: false),
        ]
        components = StructDecl(name: "DateComponents")
        components.fields = calendarComponentNames.map { StructField(name: $0, isMutable: true, type: .optional(.int), hasDefault: false) }
        component = Self.enumeration("Calendar.Component", calendarComponentNames)
        identifier = Self.enumeration("Calendar.Identifier", calendarIdentifierNames)
        dateStyle = Self.enumeration("Date.FormatStyle.DateStyle", dateStyleNames)
        timeStyle = Self.enumeration("Date.FormatStyle.TimeStyle", timeStyleNames)
    }

    private static func enumeration(_ name: String, _ cases: [String]) -> EnumDecl {
        let declaration = EnumDecl(name: name)
        declaration.cases = cases.enumerated().map { EnumCaseDecl(name: $0.element, index: $0.offset, payload: []) }
        return declaration
    }
}

extension Resolver {
    var dates: FoundationDateTypes {
        if let foundationDates { return foundationDates }
        let made = FoundationDateTypes()
        for structure in [made.timeZone, made.calendar, made.components] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        for enumeration in [made.component, made.identifier, made.dateStyle, made.timeStyle] {
            members[ObjectIdentifier(enumeration)] = NominalMembers()
        }
        nestedTypes[ObjectIdentifier(made.calendar), default: [:]]["Component"] = .enumeration(made.component)
        nestedTypes[ObjectIdentifier(made.calendar), default: [:]]["Identifier"] = .enumeration(made.identifier)
        foundationDates = made
        return made
    }

    func isFoundationDateName(_ name: String) -> Bool {
        importsSwiftUI && foundationDateTypeNames.contains(name) && structs[name] == nil && enums[name] == nil && lookup(name) == nil
    }

    func foundationDateType(named name: String) -> TypeRef? {
        guard isFoundationDateName(name) else { return nil }
        switch name {
        case dateTypeName: return .date
        case "TimeInterval": return .double
        case "Calendar": return .structure(dates.calendar)
        case "TimeZone": return .structure(dates.timeZone)
        default: return .structure(dates.components)
        }
    }

    func isCalendar(_ type: TypeRef) -> Bool {
        guard let foundationDates, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === foundationDates.calendar
    }

    func isTimeZone(_ type: TypeRef) -> Bool {
        guard let foundationDates, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === foundationDates.timeZone
    }

    func foundationDateCall(_ name: String, _ callArguments: CallArguments, expected: TypeRef?, at: Int32) throws -> Expr? {
        guard isFoundationDateName(name) else { return nil }
        switch name {
        case dateTypeName: return try dateInitializer(callArguments, at: at)
        case "Calendar": return try calendarInitializer(callArguments, at: at)
        case "TimeZone": return try timeZoneInitializer(callArguments, at: at)
        case "DateComponents": return try componentsInitializer(callArguments, at: at)
        case "TimeInterval": return try numericConversion(.double, callArguments, at: at)
        default: throw failure(.unsupportedMember, at: at, item: "\(name)(...)", alternative: "write a Double, as in let delay: TimeInterval = 2")
        }
    }

    private func dateInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels = callArguments.items.map(\.label)
        func interval(_ index: Int) throws -> Expr {
            try coerce(try expression(callArguments.items[index].value, expected: .double), to: .double, syntax: callArguments.items[index].value)
        }
        switch labels {
        case []:
            return library(.dateNow, [], .date, at: at)
        case ["timeIntervalSince1970"]:
            return library(.dateSince1970, [try interval(0)], .date, at: at)
        case ["timeIntervalSinceNow"]:
            return library(.dateSinceNow, [try interval(0)], .date, at: at)
        case ["timeIntervalSinceReferenceDate"]:
            return retyped(try interval(0), as: .date)
        case ["timeInterval", "since"]:
            let seconds = try interval(0)
            let base = try coerce(try expression(callArguments.items[1].value, expected: .date), to: .date, syntax: callArguments.items[1].value)
            return library(.dateAdding, [base, seconds], .date, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Date(\(labelList(callArguments)))", alternative: "write Date(), Date(timeIntervalSince1970:), Date(timeIntervalSinceNow:) or Date(timeInterval:since:)")
        }
    }

    func dateStaticMember(_ name: String, at: Int32) throws -> Expr {
        switch name {
        case "now": return library(.dateNow, [], .date, at: at)
        case "distantPast": return library(.dateDistantPast, [], .date, at: at)
        case "distantFuture": return library(.dateDistantFuture, [], .date, at: at)
        default: throw failure(.unsupportedMember, at: at, item: "Date.\(name)", alternative: "use Date.now, Date.distantPast or Date.distantFuture")
        }
    }

    func foundationStaticMember(_ typeName: String, _ name: String, at: Int32) throws -> Expr? {
        guard isFoundationDateName(typeName) else { return nil }
        switch (typeName, name) {
        case (dateTypeName, _):
            return try dateStaticMember(name, at: at)
        case ("Calendar", "current"), ("Calendar", "autoupdatingCurrent"):
            return currentCalendar(at: at)
        case ("TimeZone", "current"), ("TimeZone", "autoupdatingCurrent"):
            return timeZoneValue(Expr(.stringLiteral(""), type: .string, position: at), at: at)
        case ("TimeZone", "gmt"):
            return timeZoneValue(Expr(.stringLiteral("GMT"), type: .string, position: at), at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(typeName).\(name)", alternative: typeName == "Calendar" ? "use Calendar.current or Calendar(identifier:)" : "use TimeZone.current, TimeZone.gmt or TimeZone(identifier:)")
        }
    }

    func foundationImplicitMember(_ name: String, type: TypeRef, at: Int32) throws -> Expr? {
        if solver.shallow(type) == .date {
            return try dateStaticMember(name, at: at)
        }
        if isCalendar(type), name == "current" || name == "autoupdatingCurrent" {
            return currentCalendar(at: at)
        }
        if isTimeZone(type) {
            return try foundationStaticMember("TimeZone", name, at: at)
        }
        return nil
    }

    private func currentCalendar(at: Int32) -> Expr {
        let zone = timeZoneValue(Expr(.stringLiteral(""), type: .string, position: at), at: at)
        return Expr(.structInit(dates.calendar, [integerConstant(-1, at: at), zone]), type: .structure(dates.calendar), position: at)
    }

    private func timeZoneValue(_ identifier: Expr, at: Int32) -> Expr {
        Expr(.structInit(dates.timeZone, [identifier]), type: .structure(dates.timeZone), position: at)
    }

    private func calendarInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, callArguments.items[0].label == "identifier" else {
            throw failure(.unsupportedMember, at: at, item: "Calendar(\(labelList(callArguments)))", alternative: "write Calendar(identifier: .gregorian) or Calendar.current")
        }
        let identifierType = TypeRef.enumeration(dates.identifier)
        let identifier = try coerce(try expression(callArguments.items[0].value, expected: identifierType), to: identifierType, syntax: callArguments.items[0].value)
        let index = retyped(identifier, as: .int)
        let zone = timeZoneValue(Expr(.stringLiteral(""), type: .string, position: at), at: at)
        return Expr(.structInit(dates.calendar, [index, zone]), type: .structure(dates.calendar), position: at)
    }

    private func timeZoneInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        let optionalZone = TypeRef.optional(.structure(dates.timeZone))
        guard callArguments.items.count == 1 else {
            throw failure(.unsupportedMember, at: at, item: "TimeZone(\(labelList(callArguments)))", alternative: "write TimeZone(identifier: \"UTC\") or TimeZone(secondsFromGMT: 3600)")
        }
        let argument = callArguments.items[0]
        let identifier: Expr
        switch argument.label {
        case "identifier":
            let name = try coerce(try expression(argument.value, expected: .string), to: .string, syntax: argument.value)
            identifier = library(.timeZoneNamed, [name], .optional(.string), at: at)
        case "secondsFromGMT":
            let seconds = try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
            identifier = library(.timeZoneFromOffset, [seconds], .optional(.string), at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "TimeZone(\(argument.label ?? "_"):)", alternative: "write TimeZone(identifier: \"UTC\") or TimeZone(secondsFromGMT: 3600)")
        }
        let locals = LoopLocals(resolver: self, at: at)
        let found = locals.variable("$identifier", .string, mutable: false)
        let result = locals.variable("", optionalZone)
        return locals.value([
            locals.assign(result, Expr(.nilLiteral, type: optionalZone, position: at)),
            .ifElse([.optionalBinding(found, identifier)], then: [
                locals.assign(result, Expr(.optionalWrap(timeZoneValue(locals.read(found), at: at)), type: optionalZone, position: at)),
            ], otherwise: []),
        ], result: result)
    }

    private func componentsInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        var values: [Expr?] = Array(repeating: nil, count: calendarComponentNames.count)
        var last = -1
        for argument in callArguments.items {
            guard let label = argument.label, let index = calendarComponentNames.firstIndex(of: label), index > last else {
                throw failure(
                    .unsupportedMember,
                    at: argument.position,
                    item: "DateComponents(\(argument.label ?? "_"):)",
                    alternative: "pass labels among \(calendarComponentNames.joined(separator: ", ")) in that order"
                )
            }
            last = index
            values[index] = try coerce(try expression(argument.value, expected: .optional(.int)), to: .optional(.int), syntax: argument.value)
        }
        let fields = values.map { $0 ?? Expr(.nilLiteral, type: .optional(.int), position: at) }
        return Expr(.structInit(dates.components, fields), type: .structure(dates.components), position: at)
    }

    func dateMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        switch name {
        case "timeIntervalSince1970": return library(.dateIntervalSince1970, [base], .double, at: at)
        case "timeIntervalSinceNow": return library(.dateIntervalSinceNow, [base], .double, at: at)
        case "timeIntervalSinceReferenceDate": return retyped(base, as: .double)
        case "description": return library(.dateDescription, [base], .string, at: at)
        default: throw failure(.unsupportedMember, at: at, item: "Date.\(name)", alternative: dateMemberAlternative)
        }
    }

    func dateMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let labels = callArguments.items.map(\.label)
        switch (name, labels) {
        case ("timeIntervalSince", [nil]):
            let other = try coerce(try expression(callArguments.items[0].value, expected: .date), to: .date, syntax: callArguments.items[0].value)
            return library(.dateIntervalSince, [base, other], .double, at: at)
        case ("distance", ["to"]):
            let other = try coerce(try expression(callArguments.items[0].value, expected: .date), to: .date, syntax: callArguments.items[0].value)
            return library(.dateIntervalSince, [other, base], .double, at: at)
        case ("addingTimeInterval", [nil]), ("advanced", ["by"]):
            let seconds = try coerce(try expression(callArguments.items[0].value, expected: .double), to: .double, syntax: callArguments.items[0].value)
            return library(.dateAdding, [base, seconds], .date, at: at)
        case ("formatted", _):
            return try dateFormatted(base: base, callArguments, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Date.\(name)", alternative: dateMemberAlternative)
        }
    }

    func dateArithmetic(_ name: String, left: Expr, right: Expr, at: Int32) throws -> Expr {
        guard name == "+" || name == "-" else {
            throw failure(.typeMismatch, at: at, item: "'\(name)' cannot be applied to Date and TimeInterval", alternative: "use timeIntervalSince(_:) or addingTimeInterval(_:)")
        }
        let seconds = try coerceResolved(right, to: .double, at: at)
        let signed = name == "-" ? Expr(.negate(seconds), type: .double, position: at) : seconds
        return library(.dateAdding, [left, signed], .date, at: at)
    }
}
