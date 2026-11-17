import SwiftUI

let origin = Date(timeIntervalSince1970: 0)
let gaps = Array(repeating: origin, count: 20_000).map(Date.now.timeIntervalSince)
print(gaps.first == gaps.last)
