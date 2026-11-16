import SwiftUI

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "UTC")!
let start = Date(timeIntervalSince1970: 1_700_000_000)

let tomorrow = calendar.date(byAdding: .day, value: 1, to: start)!
print(tomorrow.timeIntervalSince(start))
print(calendar.startOfDay(for: start).timeIntervalSince1970)
print(calendar.component(.hour, from: start), calendar.component(.year, from: start), calendar.component(.weekday, from: start))
print(calendar.isDate(start, inSameDayAs: tomorrow), calendar.isDate(start, inSameDayAs: start.addingTimeInterval(60)))
print(calendar.isDate(start, equalTo: tomorrow, toGranularity: .month), calendar.isDateInWeekend(start))

let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: start)
print(parts.year ?? 0, parts.month ?? 0, parts.day ?? 0, parts.hour ?? 0, parts.minute ?? 0, parts.second == nil)

let target = calendar.date(byAdding: .hour, value: 30, to: start)!
let remaining = calendar.dateComponents([.day, .hour, .minute, .second], from: start, to: target)
print(remaining.day ?? -1, remaining.hour ?? -1, remaining.minute ?? -1, remaining.second ?? -1)

let made = calendar.date(from: DateComponents(year: 2024, month: 2, day: 29, hour: 12))!
print(made.timeIntervalSince1970)
var custom = DateComponents()
custom.day = 3
custom.hour = 1
print(calendar.date(byAdding: custom, to: start)!.timeIntervalSince(start))
print(calendar.date(from: DateComponents(year: 2023, month: 13, day: 40)).map { $0.timeIntervalSince1970 } ?? -1)

let days = (0..<3).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: start)) }
print(days.map { calendar.component(.day, from: $0) })
print(calendar.timeZone.identifier, TimeZone(identifier: "Nowhere/Never") == nil, TimeZone(secondsFromGMT: 3600)?.identifier ?? "")

var tokyo = Calendar(identifier: .gregorian)
tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
print(tokyo.component(.hour, from: start), tokyo.isDate(start, inSameDayAs: tomorrow))
