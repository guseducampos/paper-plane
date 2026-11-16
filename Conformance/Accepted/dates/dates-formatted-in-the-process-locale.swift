import SwiftUI

let start = Date(timeIntervalSince1970: 1_700_000_000)
let later = Date(timeIntervalSince1970: 1_700_123_456)
print(start.formatted())
print(start.formatted(date: .abbreviated, time: .shortened))
print(start.formatted(date: .numeric, time: .omitted), start.formatted(date: .long, time: .standard))
print(start.formatted(date: .complete, time: .complete))
print(start.formatted(date: .omitted, time: .shortened))
let allDay = false
print(later.formatted(date: .abbreviated, time: allDay ? .omitted : .shortened))
print(start.formatted(.dateTime.day().month().year()))
print(start.formatted(.dateTime.weekday(.abbreviated)), start.formatted(.dateTime.weekday(.wide)), start.formatted(.dateTime.weekday(.narrow)))
print(start.formatted(.dateTime.month(.wide).year()), start.formatted(.dateTime.month(.abbreviated)), start.formatted(.dateTime.day()))
print(start.formatted(.dateTime.hour().minute()), start.formatted(.dateTime.hour().minute().second()))
print(start.formatted(.dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits)))
print(start.formatted(.dateTime), start.formatted(.dateTime.era().quarter().week()))
print(later.formatted(.iso8601))
