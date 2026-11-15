import SwiftUI

var ids: [UUID] = []
for _ in 0..<200 {
    ids.append(UUID())
}
var distinct = true
for index in 0..<ids.count {
    for other in 0..<index where ids[other] == ids[index] {
        distinct = false
    }
}
let texts = ids.map { $0.uuidString }
print(distinct, texts.allSatisfy { $0.count == 36 && $0 == $0.uppercased() })
print(texts.allSatisfy { UUID(uuidString: $0) != nil }, ids.allSatisfy { UUID(uuidString: $0.uuidString) == $0 })
