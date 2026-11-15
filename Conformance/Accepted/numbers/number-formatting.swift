import SwiftUI

let doubles: [Double] = [0, 1234.5678, -0.5, 1e9, 0.125, 2.0 / 3.0]
for value in doubles {
    print(value.formatted(), value.formatted(.number), value.formatted(.number.precision(.fractionLength(2))))
    print(value.formatted(.number.precision(.fractionLength(0...4))), value.formatted(.percent), value.formatted(.currency(code: "USD")))
    print(value.formatted(.currency(code: "EUR").precision(.fractionLength(0))), value.formatted(.percent.precision(.fractionLength(1))))
}
let integers = [0, 7, -1234567, Int.max]
for value in integers {
    print(value.formatted(), value.formatted(.number), value.formatted(.percent), value.formatted(.currency(code: "USD")))
    print(value.formatted(.number.precision(.fractionLength(2))))
}
