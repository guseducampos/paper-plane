import SwiftUI

print(TimeZone(secondsFromGMT: Int.max) == nil)
print(TimeZone(secondsFromGMT: -64_801) == nil)
print(TimeZone(secondsFromGMT: 3600) == nil)
