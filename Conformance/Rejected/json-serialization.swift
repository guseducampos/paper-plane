import SwiftUI

let data = try? JSONSerialization.data(withJSONObject: ["a": 1])
print(data?.count ?? 0)
