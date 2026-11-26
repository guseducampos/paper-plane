import SwiftUI

extension Date {
    var nextDay: Date { addingTimeInterval(86_400) }
    func days(until other: Date) -> Int {
        Int(other.timeIntervalSince(self) / 86_400)
    }
    static let reference = Date(timeIntervalSince1970: 1_700_000_000)
}

let start = Date.reference
print(start.nextDay.timeIntervalSince1970)
print(start.days(until: start.nextDay.nextDay))
