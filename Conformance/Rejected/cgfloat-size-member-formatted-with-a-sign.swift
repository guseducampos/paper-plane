import SwiftUI
let size = CGSize(width: 2.5, height: 3)
print(size.width.formatted(.number.sign(strategy: .always())))
