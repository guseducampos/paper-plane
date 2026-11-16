import SwiftUI

var letters = ["a", "b", "c"]
print("before")
letters.move(fromOffsets: IndexSet(integer: 0), toOffset: 4)
print(letters)
