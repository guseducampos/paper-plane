import SwiftUI

func describe<Calendar>(_ value: Calendar) -> Int {
    let calendar = Calendar.current
    return calendar.component(.year, from: Date(timeIntervalSince1970: 0))
}

print(describe(3))
