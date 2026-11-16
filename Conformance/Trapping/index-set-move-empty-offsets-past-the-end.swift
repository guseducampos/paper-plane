import SwiftUI

var letters = ["a", "b", "c"]
print("before")
letters.move(fromOffsets: IndexSet(), toOffset: 9)
print(letters)
