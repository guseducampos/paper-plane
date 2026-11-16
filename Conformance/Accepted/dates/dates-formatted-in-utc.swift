import SwiftUI

let start = Date(timeIntervalSince1970: 1_700_000_000)
print(start.formatted(.iso8601))
print(Date(timeIntervalSince1970: 0).formatted(.iso8601))
