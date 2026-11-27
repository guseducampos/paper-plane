import SwiftUI

let d = -2
let e = 3
print(1.5.formatted(.number.precision(.fractionLength(-d))))
print(1.5.formatted(.number.precision(.fractionLength((e)))))
print(1.5.formatted(.number.precision(.fractionLength(-(d - 1)))))
print(1234.5.formatted(.number.precision(.significantDigits(+e))))
print(1.5.formatted(.number.precision(.fractionLength(e > 2 ? 1 : 4))))
print(1.23456.formatted(.number.precision(.fractionLength(0..<3))), 1.23456.formatted(.number.precision(.fractionLength(0..<0))))
print(1.23456.formatted(.number.precision(.fractionLength(2..<5))), 1.5.formatted(.number.precision(.fractionLength(4..<5))))
print(1234.5678.formatted(.number.precision(.significantDigits(1..<3))), 1234.5678.formatted(.number.precision(.significantDigits(0..<1))))
let open = 1..<e
print(9.87654.formatted(.percent.precision(.fractionLength(open))), 42.formatted(.currency(code: "USD").precision(.fractionLength(open))))
print(1.5.formatted(.number.precision(.fractionLength(Int.min..<Int.max))).count, 1.5.formatted(.number.precision(.fractionLength(998..<Int.max))).count)
let halfOpenExtremes = [Int.min..<Int.min, -5..<(-1), 2000..<3000, Int.max..<Int.max, 0..<Int.max]
for range in halfOpenExtremes {
    print(1.5.formatted(.number.precision(.fractionLength(range))).count, 1234.formatted(.number.precision(.significantDigits(range))).count)
}
