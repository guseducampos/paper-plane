import SwiftUI

let zero = 0.0
let nanDate = Date(timeIntervalSinceReferenceDate: zero / zero)
let other = Date(timeIntervalSince1970: 1_700_000_000)

print(nanDate <= other, nanDate < other, nanDate == other, nanDate > other, nanDate >= other, nanDate != other)
print(other <= nanDate, other < nanDate, other == nanDate, other > nanDate, other >= nanDate)
print(nanDate == nanDate, nanDate <= nanDate, nanDate < nanDate)
print(nanDate.timeIntervalSinceReferenceDate.isNaN, nanDate.timeIntervalSince(other).isNaN)
