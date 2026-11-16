var numbers = Set<Int>()
print(numbers.isEmpty, numbers.count)
numbers.insert(3)
numbers.insert(1)
numbers.insert(3)
print(numbers.count, numbers.contains(3), numbers.contains(2))
print(numbers.sorted())

let fromArray = Set([4, 2, 4, 2, 9])
print(fromArray.count, fromArray.sorted())

let tags: Set<String> = ["swift", "ui", "swift"]
print(tags.count, tags.sorted())

var empty: Set<Double> = []
empty.insert(2.5)
print(empty.count)

struct Item {
    let name: String
    let category: String
}

let items = [Item(name: "a", category: "fruit"), Item(name: "b", category: "veg"), Item(name: "c", category: "fruit")]
let categories = Set(items.map(\.category))
print(categories.sorted())
print(["All"] + Set(items.map { $0.category }).sorted())

let firstInsert = numbers.insert(7)
print(firstInsert.inserted, firstInsert.memberAfterInsert)
let secondInsert = numbers.insert(7)
print(secondInsert.inserted, secondInsert.memberAfterInsert)
if numbers.insert(8).inserted {
    print("added 8")
}

print(numbers.remove(1) ?? -1)
print(numbers.remove(100) ?? -1)
print(numbers.sorted())
numbers.removeAll()
print(numbers.isEmpty)

struct Selection {
    var selected: Set<Int> = [2]

    mutating func toggle(_ id: Int) {
        if selected.contains(id) {
            selected.remove(id)
        } else {
            selected.insert(id)
        }
    }
}
var selection = Selection()
selection.toggle(1)
selection.toggle(2)
selection.toggle(3)
print(selection.selected.sorted())

var total = 0
for value in fromArray {
    total += value
}
print(total)
print(fromArray.map { $0 * 10 }.sorted())
let evens = fromArray.filter { $0 % 2 == 0 }
print(evens.count, evens.contains(4), evens.sorted())
print(Array(fromArray).sorted())
print(fromArray.reduce(0, +), fromArray.min() ?? 0, fromArray.max() ?? 0)
print(fromArray.contains { $0 > 5 }, fromArray.allSatisfy { $0 > 0 })
print(Set([5]))
print(Set<Int>())
print("one \(Set(["x"]))")
