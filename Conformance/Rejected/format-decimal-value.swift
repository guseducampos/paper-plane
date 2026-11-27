import SwiftUI
let amount = Decimal(string: "1.5")!
print(amount.formatted(.currency(code: "USD")))
