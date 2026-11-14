import SwiftUI

let missing: Color? = .none
let present: Color? = .some(.red)
var chosen: Color? = nil
print(missing == nil, present == nil, chosen == nil)
chosen = .blue
print(chosen == nil)
