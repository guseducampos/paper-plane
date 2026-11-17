import SwiftUI

let dates = [Date(timeIntervalSince1970: 0)]
print(dates.map(Calendar.current.startOfDay).count)
