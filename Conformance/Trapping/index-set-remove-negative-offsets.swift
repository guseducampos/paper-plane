import SwiftUI

var letters = ["a", "b", "c"]
print("before")
letters.remove(atOffsets: IndexSet([-2, 1]))
print(letters)
