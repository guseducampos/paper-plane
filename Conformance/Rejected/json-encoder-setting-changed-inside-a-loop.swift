import SwiftUI

let encoder = JSONEncoder()
var sizes: [Int] = []
for round in 0..<2 {
    encoder.outputFormatting = round == 0 ? .sortedKeys : .prettyPrinted
    sizes.append((try? encoder.encode(["a": round]))?.count ?? 0)
}
print(sizes)
