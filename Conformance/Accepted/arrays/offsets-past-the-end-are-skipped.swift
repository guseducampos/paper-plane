import SwiftUI

var letters = ["a", "b", "c"]
print("before")
letters.remove(atOffsets: IndexSet([1, 5]))
print(letters)
var moved = ["a", "b", "c"]
moved.move(fromOffsets: IndexSet([0, 7]), toOffset: 2)
print(moved)
