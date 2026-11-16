import SwiftUI

let offsets = IndexSet([1, 3])
let odd = offsets.filter { $0 > 1 }
print(odd.count)
