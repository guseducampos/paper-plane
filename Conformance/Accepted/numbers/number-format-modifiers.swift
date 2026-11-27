import SwiftUI

let doubles: [Double] = [0, 1234.5678, -0.5, 1e9, 0.125, 2.0 / 3.0, -98765.4321]
let digits = 2
let span = 1...3
let codes = ["USD", "EUR", "JPY"]
for value in doubles {
    print(value.formatted(.number.grouping(.never)), value.formatted(.number.grouping(.automatic)))
    print(value.formatted(.number.sign(strategy: .always())), value.formatted(.number.sign(strategy: .never)), value.formatted(.number.sign(strategy: .automatic)))
    print(value.formatted(.number.notation(.scientific)), value.formatted(.number.notation(.automatic)), value.formatted(.number.notation(.compactName)))
    print(value.formatted(.number.precision(.significantDigits(3))), value.formatted(.number.precision(.significantDigits(1...2))))
    print(value.formatted(.number.precision(.fractionLength(digits))), value.formatted(.number.precision(.fractionLength(0...digits))), value.formatted(.number.precision(.fractionLength(span))))
    print(value.formatted(.percent.precision(.fractionLength(1)).sign(strategy: .always())), value.formatted(.percent.grouping(.never)))
    for code in codes {
        print(value.formatted(.currency(code: code).sign(strategy: .always()).precision(.fractionLength(digits))), value.formatted(.currency(code: code).grouping(.never)))
    }
    print(value.formatted(.number.precision(.significantDigits(2)).grouping(.never).sign(strategy: .always()).notation(.scientific)))
}
let integers = [0, 7, -1234567, Int.max, Int.min]
for value in integers {
    print(value.formatted(.number.grouping(.never)), value.formatted(.number.sign(strategy: .always())), value.formatted(.number.notation(.scientific)))
    print(value.formatted(.number.precision(.significantDigits(2))), value.formatted(.number.precision(.fractionLength(digits))), value.formatted(.percent.sign(strategy: .always())))
    print(value.formatted(.currency(code: "USD").sign(strategy: .never).precision(.fractionLength(0))), value.formatted(.number.notation(.compactName).precision(.significantDigits(1...3))))
}
let lengths = [0, 1, 15, 998, 999, 1000, 10_000]
for length in lengths {
    print(length, 1.5.formatted(.number.precision(.fractionLength(length))).count, 1.5.formatted(.number.precision(.significantDigits(length))).count)
    print(15.formatted(.percent.precision(.fractionLength(length))).count, 1.5.formatted(.currency(code: "USD").precision(.significantDigits(length))).count)
}
let ranges = [Int.min...Int.max, -5...(-1), -1...2, 0...0, 998...999, 999...1000, 0...Int.max]
for range in ranges {
    print(1.5.formatted(.number.precision(.fractionLength(range))).count, 1234.formatted(.number.precision(.significantDigits(range))).count)
}
