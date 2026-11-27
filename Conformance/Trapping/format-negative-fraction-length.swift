import SwiftUI

let lengths = [2, 0, -1]
for length in lengths {
    print(1.25.formatted(.number.precision(.fractionLength(length))))
}
