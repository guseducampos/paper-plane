import SwiftUI

let start = Date(timeIntervalSince1970: 0)
let end = Date(timeIntervalSince1970: 60)
print(max(start, end).timeIntervalSince1970)
