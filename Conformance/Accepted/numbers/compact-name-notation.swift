import SwiftUI

for value in [0, 7, 999, 1_000, 1_234, 12_345, 999_999, 1_000_000, 2_500_000_000, -45_600] {
    print(value.formatted(.number.notation(.compactName)))
}
for value in [0.5, 1_234.5, 98_765.4321, -3_200_000.0] {
    print(value.formatted(.number.notation(.compactName)), value.formatted(.number.notation(.compactName).precision(.fractionLength(2))))
}
print(1_250.formatted(.number.notation(.compactName).precision(.fractionLength(0...1))))
