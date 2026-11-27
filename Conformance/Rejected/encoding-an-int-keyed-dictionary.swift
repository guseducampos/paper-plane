import SwiftUI

let data = try? JSONEncoder().encode([1: "one", 2: "two"])
print(data?.count ?? 0)
