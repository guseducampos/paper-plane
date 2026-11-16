import SwiftUI

var letters = ["a", "b", "c", "d"]
print("before")
letters.move(fromOffsets: IndexSet([-1, 2]), toOffset: 0)
print(letters)
