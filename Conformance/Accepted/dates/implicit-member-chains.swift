import SwiftUI

struct Event {
    let name: String
    let date: Date
}

let start = Date(timeIntervalSince1970: 1_700_000_000)
let events = [
    Event(name: "Launch", date: start.addingTimeInterval(60)),
    Event(name: "Later", date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-86_400)),
]
for event in events {
    print(event.name, event.date.timeIntervalSince1970)
}
let soon: Date = .now.addingTimeInterval(3_600)
let optionalSoon: Date? = .now.addingTimeInterval(60)
print(soon > start, optionalSoon != nil)
let pick: Date = .distantPast.addingTimeInterval(0)
print(pick < start)
