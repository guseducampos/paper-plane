import SwiftUI

var due: [String: Date] = ["x": Date(timeIntervalSince1970: 1_000)]
due["a", default: Date(timeIntervalSince1970: 0)] += 60
due["x", default: Date(timeIntervalSince1970: 0)] -= 10
print(due["a"]?.timeIntervalSince1970 ?? -1, due["x"]?.timeIntervalSince1970 ?? -1, due.count)
