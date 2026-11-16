import SwiftUI

let start = Date(timeIntervalSince1970: 1_700_000_000)
let later = start.addingTimeInterval(3_600)
print(start.timeIntervalSince1970, later.timeIntervalSince1970)
print(later.timeIntervalSince(start), start.timeIntervalSince(later))
print(start < later, start == later, later > start, start <= start, start != later)
print(start)
print("at \(later)")
print(String(describing: start + 60))
let interval: TimeInterval = 90
var moving = start
moving += interval
moving -= 30
print(moving.timeIntervalSince1970, (start - 1).timeIntervalSince1970)
print(Date(timeIntervalSinceReferenceDate: 0), Date(timeInterval: 10, since: start).timeIntervalSince1970)
print(Date.distantPast < start, Date.distantFuture > start, Date.distantPast.timeIntervalSince1970)
print(start.distance(to: later), start.advanced(by: 5).timeIntervalSince1970)

struct Event: Hashable, Identifiable {
    let id: Int
    let title: String
    var date: Date = Date(timeIntervalSince1970: 0)
}

let events = [
    Event(id: 1, title: "b", date: later),
    Event(id: 2, title: "a", date: start),
    Event(id: 3, title: "c"),
]
print(events.sorted { $0.date < $1.date }.map(\.title))
print(events.map(\.date).sorted().map(\.timeIntervalSince1970))
print(events.map(\.date).max()?.timeIntervalSince1970 ?? 0, events.map(\.date).min()?.timeIntervalSince1970 ?? 0)
print(events[0] == Event(id: 1, title: "b", date: later), events.contains { $0.date == start })
var seen: Set<Date> = [start, start, later]
print(seen.count, seen.contains(later))
var byDay: [Date: String] = [start: "start"]
byDay[later] = "later"
print(byDay[start] ?? "", byDay.count)
let optional: Date? = nil
print(optional == nil, [start, later].firstIndex(of: later) ?? -1)
