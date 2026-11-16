import SwiftUI

let week = Calendar.current.dateInterval(of: .weekOfYear, for: Date(timeIntervalSince1970: 0))
print(week == nil)
