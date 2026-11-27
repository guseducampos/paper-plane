import SwiftUI

let value: any Encodable = 5
let data = try? JSONEncoder().encode(value)
print(data?.count ?? 0)
