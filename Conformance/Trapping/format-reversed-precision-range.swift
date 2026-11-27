import SwiftUI

let lows = [0, 3]
let highs = [2, 1]
for index in 0..<2 {
    print(9.875.formatted(.number.precision(.fractionLength(lows[index]...highs[index]))))
}
