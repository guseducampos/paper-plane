import SwiftUI

var letters = ["a", "b", "c"]
print("before")
letters.move(fromOffsets: IndexSet(integer: 1), toOffset: -1)
print(letters)
