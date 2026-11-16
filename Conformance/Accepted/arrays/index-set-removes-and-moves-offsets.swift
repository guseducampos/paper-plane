import SwiftUI

var letters = ["a", "b", "c", "d", "e", "f"]
letters.remove(atOffsets: IndexSet(integer: 1))
print(letters)
letters.remove(atOffsets: IndexSet([3, 0, 3]))
print(letters)
letters.remove(atOffsets: IndexSet())
print(letters)

var numbers = [10, 20, 30, 40, 50]
numbers.move(fromOffsets: IndexSet(integer: 0), toOffset: 3)
print(numbers)
numbers.move(fromOffsets: IndexSet([1, 3]), toOffset: 0)
print(numbers)
numbers.move(fromOffsets: IndexSet([0, 4]), toOffset: 5)
print(numbers)
numbers.move(fromOffsets: IndexSet(integer: 2), toOffset: 2)
print(numbers)
numbers.move(fromOffsets: IndexSet(integer: 2), toOffset: 3)
print(numbers)
numbers.move(fromOffsets: IndexSet([1, 2, 3]), toOffset: 2)
print(numbers)
numbers.move(fromOffsets: IndexSet(), toOffset: 1)
print(numbers)

struct Item {
    var name: String
    var done: Bool
}

struct Store {
    var items = [Item(name: "milk", done: false), Item(name: "eggs", done: true), Item(name: "tea", done: false)]

    mutating func delete(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }

    mutating func move(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
    }
}

var store = Store()

let offsets = IndexSet([4, 1, 3, 1])
for index in offsets {
    print("offset \(index)")
}
print(offsets.first ?? -1, offsets.last ?? -1, offsets.count, offsets.isEmpty)
print(offsets.contains(3), offsets.contains(2))
print(IndexSet().first == nil, IndexSet().isEmpty, IndexSet().count)
let picked: [Int] = [2, 0]
let fromArray = IndexSet(picked)
print(fromArray.count, fromArray.first ?? -1)

store.move(from: IndexSet(integer: 2), to: 0)
print(store.items.map(\.name))
store.delete(at: IndexSet(integer: 1))
print(store.items.map(\.name))
var copy = store.items
copy.remove(atOffsets: IndexSet(integer: 0))
print(store.items.count, copy.count)
let doubled = offsets.map { $0 * 2 }
print(doubled, offsets.contains { $0 > 3 }, offsets.reduce(0, +), offsets.max() ?? 0, Array(offsets))
