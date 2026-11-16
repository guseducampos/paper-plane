import SwiftUI

let style = Date.FormatStyle(date: .long, time: .omitted)
print(Date(timeIntervalSince1970: 0).formatted(style))
