import SwiftUI

let calendar = Calendar.current
let days = calendar.range(of: .day, in: .month, for: Date(timeIntervalSince1970: 0))
print(days?.count ?? 0)
