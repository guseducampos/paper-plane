import SwiftUI

func length(_ value: Int) -> Int {
    print("length", value)
    return value
}

print(1.5.formatted(.number.precision(.fractionLength(1)).precision(.fractionLength(3))))
print(1.5.formatted(.number.precision(.fractionLength(length(1))).grouping(.never).precision(.fractionLength(length(3)))))
print(1234.5.formatted(.number.precision(.fractionLength(length(0)...length(1))).precision(.significantDigits(length(2)))))
print(1234.5.formatted(.number.grouping(.never).sign(strategy: .always()).grouping(.automatic).sign(strategy: .never)))
print(7.formatted(.percent.precision(.significantDigits(length(-1))).precision(.fractionLength(length(2)))))
print(0.5.formatted(.number.notation(.scientific).notation(.automatic).precision(.fractionLength(length(1)...length(2))).precision(.fractionLength(length(3)...length(4)))))
