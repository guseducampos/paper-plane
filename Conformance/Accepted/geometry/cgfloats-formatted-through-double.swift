import SwiftUI
let size = CGSize(width: 2.5, height: 3)
let rect = CGRect(x: 1, y: 2, width: 3, height: 4)
print(Double(size.width).formatted(.number), Double(rect.midX).formatted(.percent), size.height.formatted(), rect.width.formatted())
print(rect.midX.formatted(.currency(code: "USD")), size.width.formatted(.currency(code: "EUR").precision(.fractionLength(1))))
