import SwiftUI

let odd = [Date(timeIntervalSince1970: Double.nan), Date(timeIntervalSince1970: Double.infinity), Date(timeIntervalSince1970: 1e300)]
for date in odd {
    print("[\(date)]", date.timeIntervalSince1970, date == date, date < Date.distantFuture)
}
print(odd[0] == odd[0], Set(odd).count)
