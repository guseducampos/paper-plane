import SwiftUI
struct Point { let x: Int }
extension Point { @ViewBuilder var doubled: Int { x * 2 } }
print(Point(x: 1).doubled)
