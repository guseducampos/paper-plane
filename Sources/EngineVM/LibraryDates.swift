import EngineBytecode
import Foundation

let largestCalendarSeconds = 1e12
let dateComponentFieldCount = 14

private let componentsInOrder: [Calendar.Component] = [
    .era, .year, .month, .day, .hour, .minute, .second, .nanosecond, .weekday, .weekdayOrdinal, .quarter, .weekOfMonth, .weekOfYear,
    .yearForWeekOfYear,
]

private let calendarIdentifierOrder: [Calendar.Identifier] = [
    .gregorian, .iso8601, .buddhist, .chinese, .coptic, .hebrew, .indian, .islamic, .islamicCivil, .japanese, .persian, .republicOfChina,
]

private let calendarOperations: Set<LibraryOperation> = [
    .calendarByAdding, .calendarStartOfDay, .calendarIsDateIn, .calendarIsSameDay, .calendarIsEqualTo, .calendarComponent,
    .calendarComponentsOf, .calendarComponentsBetween, .calendarDateFromComponents, .calendarByAddingComponents,
]

func dateDescription(_ seconds: Double) -> String {
    Date(timeIntervalSinceReferenceDate: seconds).description
}

private func date(_ registers: LibraryRegisters, _ index: Int) -> Date {
    Date(timeIntervalSinceReferenceDate: registers.double(index))
}

private func isCalendarSafe(_ seconds: Double) -> Bool {
    seconds.isFinite && abs(seconds) <= largestCalendarSeconds
}

extension Machine {
    func performDateOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .dateNow:
            registers.resultRaw[0] = doubleBits(Date().timeIntervalSinceReferenceDate)
        case .dateSince1970:
            registers.resultRaw[0] = doubleBits(Date(timeIntervalSince1970: registers.double(0)).timeIntervalSinceReferenceDate)
        case .dateSinceNow:
            registers.resultRaw[0] = doubleBits(Date(timeIntervalSinceNow: registers.double(0)).timeIntervalSinceReferenceDate)
        case .dateDistantPast:
            registers.resultRaw[0] = doubleBits(Date.distantPast.timeIntervalSinceReferenceDate)
        case .dateDistantFuture:
            registers.resultRaw[0] = doubleBits(Date.distantFuture.timeIntervalSinceReferenceDate)
        case .dateIntervalSince1970:
            registers.resultRaw[0] = doubleBits(date(registers, 0).timeIntervalSince1970)
        case .dateIntervalSinceNow:
            registers.resultRaw[0] = doubleBits(date(registers, 0).timeIntervalSinceNow)
        case .dateIntervalSince:
            registers.resultRaw[0] = doubleBits(date(registers, 0).timeIntervalSince(date(registers, 1)))
        case .dateAdding:
            registers.resultRaw[0] = doubleBits(date(registers, 0).addingTimeInterval(registers.double(1)).timeIntervalSinceReferenceDate)
        case .dateDescription:
            storeString(dateDescription(registers.double(0)), into: registers.resultRefs)
        case .timeZoneNamed:
            storeOptionalString(TimeZone(identifier: registers.string(0))?.identifier, registers: registers)
        case .timeZoneFromOffset:
            let seconds = registers.raw[0]
            let zone = abs(seconds) <= 18 * 3600 ? TimeZone(secondsFromGMT: seconds) : nil
            storeOptionalString(zone?.identifier, registers: registers)
        case .dateRowKey:
            let seconds = registers.double(0)
            registers.resultRaw[0] = seconds == 0 ? 0 : doubleBits(seconds)
        case .checkDateRange:
            guard registers.double(0) <= registers.double(1) else { return .invalidRange }
        case .timeZoneIdentifier:
            storeString(timeZone(registers.string(0)).identifier, into: registers.resultRefs)
        default:
            return performCalendarOperation(operation, registers)
        }
        return nil
    }

    private func performCalendarOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        guard calendarOperations.contains(operation) else {
            return performDateFormatOperation(operation, registers)
        }
        let calendar = calendar(registers)
        switch operation {
        case .calendarByAdding:
            guard isCalendarSafe(registers.double(3)), abs(registers.raw[2]) <= 1_000_000_000 else { return .invalidDate }
            storeOptionalDate(calendar.date(byAdding: component(registers.raw[1]), value: registers.raw[2], to: date(registers, 3)), registers)
        case .calendarStartOfDay:
            guard isCalendarSafe(registers.double(1)) else { return .invalidDate }
            registers.resultRaw[0] = doubleBits(calendar.startOfDay(for: date(registers, 1)).timeIntervalSinceReferenceDate)
        case .calendarIsDateIn:
            guard isCalendarSafe(registers.double(2)) else { return .invalidDate }
            registers.resultRaw[0] = isDate(in: registers.raw[1], date(registers, 2), calendar) ? 1 : 0
        case .calendarIsSameDay:
            guard isCalendarSafe(registers.double(1)), isCalendarSafe(registers.double(2)) else { return .invalidDate }
            registers.resultRaw[0] = calendar.isDate(date(registers, 1), inSameDayAs: date(registers, 2)) ? 1 : 0
        case .calendarIsEqualTo:
            guard isCalendarSafe(registers.double(1)), isCalendarSafe(registers.double(2)) else { return .invalidDate }
            registers.resultRaw[0] = calendar.isDate(date(registers, 1), equalTo: date(registers, 2), toGranularity: component(registers.raw[3])) ? 1 : 0
        case .calendarComponent:
            guard isCalendarSafe(registers.double(2)) else { return .invalidDate }
            registers.resultRaw[0] = calendar.component(component(registers.raw[1]), from: date(registers, 2))
        case .calendarComponentsOf:
            guard isCalendarSafe(registers.double(1)) else { return .invalidDate }
            storeComponents(calendar.dateComponents(componentSet(registers.refs[1]), from: date(registers, 1)), registers.resultRaw)
        case .calendarComponentsBetween:
            guard isCalendarSafe(registers.double(1)), isCalendarSafe(registers.double(2)) else { return .invalidDate }
            storeComponents(calendar.dateComponents(componentSet(registers.refs[1]), from: date(registers, 1), to: date(registers, 2)), registers.resultRaw)
        case .calendarDateFromComponents:
            guard let components = readComponents(registers.raw + 1) else { return .invalidDate }
            storeOptionalDate(calendar.date(from: components), registers)
        case .calendarByAddingComponents:
            let dateIndex = 1 + dateComponentFieldCount * 2
            guard let components = readComponents(registers.raw + 1), isCalendarSafe(registers.double(dateIndex)) else { return .invalidDate }
            storeOptionalDate(calendar.date(byAdding: components, to: date(registers, dateIndex)), registers)
        default:
            return performDateFormatOperation(operation, registers)
        }
        return nil
    }

    private func calendar(_ registers: LibraryRegisters) -> Calendar {
        let index = registers.raw[0]
        var made = calendarIdentifierOrder.indices.contains(index) ? Calendar(identifier: calendarIdentifierOrder[index]) : Calendar.current
        if let zone = registers.refs[0].map({ stringValue($0) }), !zone.isEmpty {
            made.timeZone = timeZone(zone)
        }
        return made
    }

    func timeZone(_ identifier: String) -> TimeZone {
        identifier.isEmpty ? TimeZone.current : TimeZone(identifier: identifier) ?? TimeZone.current
    }

    private func component(_ index: Int) -> Calendar.Component {
        componentsInOrder.indices.contains(index) ? componentsInOrder[index] : .day
    }

    private func componentSet(_ array: Ref) -> Set<Calendar.Component> {
        let elements = arrayPointer(array)
        var found = Set<Calendar.Component>()
        if let raw = elements.pointee.raw {
            for index in 0..<elements.pointee.count {
                found.insert(component(raw[index * Int(elements.pointee.rawStride)]))
            }
        }
        return found
    }

    private func isDate(in kind: Int, _ value: Date, _ calendar: Calendar) -> Bool {
        switch kind {
        case 0: calendar.isDateInToday(value)
        case 1: calendar.isDateInYesterday(value)
        case 2: calendar.isDateInTomorrow(value)
        default: calendar.isDateInWeekend(value)
        }
    }

    private func storeOptionalDate(_ value: Date?, _ registers: LibraryRegisters) {
        registers.resultRaw[0] = value == nil ? 0 : 1
        registers.resultRaw[1] = doubleBits(value?.timeIntervalSinceReferenceDate ?? 0)
    }

    private func storeComponents(_ components: DateComponents, _ slots: UnsafeMutablePointer<Int>) {
        for (index, component) in componentsInOrder.enumerated() {
            let value = components.value(for: component)
            slots[index * 2] = value == nil ? 0 : 1
            slots[index * 2 + 1] = value ?? 0
        }
    }

    private func readComponents(_ slots: UnsafeMutablePointer<Int>) -> DateComponents? {
        var components = DateComponents()
        for (index, component) in componentsInOrder.enumerated() where slots[index * 2] != 0 {
            let value = slots[index * 2 + 1]
            guard abs(value) <= 1_000_000_000 else { return nil }
            components.setValue(value, for: component)
        }
        return components
    }
}

private let dateStyles: [Date.FormatStyle.DateStyle] = [.omitted, .numeric, .abbreviated, .long, .complete]
private let timeStyles: [Date.FormatStyle.TimeStyle] = [.omitted, .shortened, .standard, .complete]
private let relativePresentations: [Date.RelativeFormatStyle.Presentation] = [.numeric, .named]
private let relativeUnitsStyles: [Date.RelativeFormatStyle.UnitsStyle] = [.wide, .abbreviated, .narrow, .spellOut]

enum DateFormatField: Int {
    case era
    case year
    case quarter
    case month
    case week
    case day
    case weekday
    case hour
    case minute
    case second
}

let dateFormatFieldOptions = 16

extension Machine {
    fileprivate func performDateFormatOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .dateFormatted:
            guard isCalendarSafe(registers.double(0)) else { return .invalidDate }
            storeString(date(registers, 0).formatted(), into: registers.resultRefs)
        case .dateFormattedStyles:
            guard isCalendarSafe(registers.double(0)) else { return .invalidDate }
            let dateStyle = dateStyles.indices.contains(registers.raw[1]) ? dateStyles[registers.raw[1]] : .numeric
            let timeStyle = timeStyles.indices.contains(registers.raw[2]) ? timeStyles[registers.raw[2]] : .shortened
            storeString(date(registers, 0).formatted(date: dateStyle, time: timeStyle), into: registers.resultRefs)
        case .dateFormattedFields:
            guard isCalendarSafe(registers.double(0)) else { return .invalidDate }
            storeString(date(registers, 0).formatted(fieldStyle(registers.refs[0])), into: registers.resultRefs)
        case .dateFormattedRelative:
            guard isCalendarSafe(registers.double(0)) else { return .invalidDate }
            let presentation = relativePresentations.indices.contains(registers.raw[1]) ? relativePresentations[registers.raw[1]] : .numeric
            let units = relativeUnitsStyles.indices.contains(registers.raw[2]) ? relativeUnitsStyles[registers.raw[2]] : .wide
            storeString(date(registers, 0).formatted(.relative(presentation: presentation, unitsStyle: units)), into: registers.resultRefs)
        case .dateFormattedISO8601:
            guard isCalendarSafe(registers.double(0)) else { return .invalidDate }
            storeString(date(registers, 0).formatted(.iso8601), into: registers.resultRefs)
        default:
            return nil
        }
        return nil
    }

    private func fieldStyle(_ codes: Ref) -> Date.FormatStyle {
        var style = Date.FormatStyle.dateTime
        let array = arrayPointer(codes)
        guard let raw = array.pointee.raw else { return style }
        for index in 0..<array.pointee.count {
            let code = raw[index * Int(array.pointee.rawStride)]
            style = applying(code / dateFormatFieldOptions, option: code % dateFormatFieldOptions, to: style)
        }
        return style
    }

    private func applying(_ field: Int, option: Int, to style: Date.FormatStyle) -> Date.FormatStyle {
        switch DateFormatField(rawValue: field) {
        case .era?:
            return style.era([.abbreviated, .wide, .narrow][min(option, 2)])
        case .year?:
            return style.year([.defaultDigits, .twoDigits][min(option, 1)])
        case .quarter?:
            return style.quarter([.abbreviated, .oneDigit, .twoDigits, .wide, .narrow][min(option, 4)])
        case .month?:
            return style.month([.abbreviated, .defaultDigits, .twoDigits, .wide, .narrow][min(option, 4)])
        case .week?:
            return style.week([.defaultDigits, .twoDigits, .weekOfMonth][min(option, 2)])
        case .day?:
            return style.day([.defaultDigits, .twoDigits, .ordinalOfDayInMonth][min(option, 2)])
        case .weekday?:
            return style.weekday([.abbreviated, .wide, .narrow, .short, .oneDigit, .twoDigits][min(option, 5)])
        case .hour?:
            return style.hour()
        case .minute?:
            return style.minute([.defaultDigits, .twoDigits][min(option, 1)])
        case .second?:
            return style.second([.defaultDigits, .twoDigits][min(option, 1)])
        case nil:
            return style
        }
    }
}
