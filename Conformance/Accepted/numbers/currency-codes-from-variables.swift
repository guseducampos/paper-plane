import SwiftUI

let codes = ["USD", "EUR", "JPY", "BRL"]
for code in codes {
    print(1234.5.formatted(.currency(code: code)), 42.formatted(.currency(code: code)))
}
var chosen = "GBP"
print(9.99.formatted(.currency(code: chosen).precision(.fractionLength(0))))
chosen = "CHF"
print((-3.25).formatted(.currency(code: chosen)))
