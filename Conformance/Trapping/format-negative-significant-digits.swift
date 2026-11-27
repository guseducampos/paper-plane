import SwiftUI

var digits = 1
while digits > -3 {
    print(1234.formatted(.percent.precision(.significantDigits(digits))))
    digits -= 1
}
