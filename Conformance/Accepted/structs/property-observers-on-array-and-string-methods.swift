import SwiftUI

struct Lists {
    var numbers: [Int] = [5, 4, 3, 2, 1] {
        didSet { print("numbers", oldValue, "->", numbers) }
    }
    var empty: [Int] = [] {
        didSet { print("empty", oldValue, "->", empty) }
    }
    var text = "hello" {
        didSet { print("text", oldValue, "->", text) }
    }
    var simple: [Int] = [] {
        didSet { print("simple", simple.count) }
    }
}

var lists = Lists()
print("removeFirst")
_ = lists.numbers.removeFirst()
lists.numbers.removeFirst(1)
print("removeLast count")
lists.numbers.removeLast(1)
print("append contents")
lists.numbers.append(contentsOf: [8, 9])
lists.empty.append(contentsOf: [])
print("insert")
lists.numbers.insert(0, at: 0)
print("sort by")
lists.numbers.sort(by: >)
lists.numbers.sort { $0 < $1 }
print("remove all where none match")
lists.numbers.removeAll { $0 > 100 }
lists.empty.removeAll()
print("move and remove offsets")
lists.numbers.move(fromOffsets: IndexSet(integer: 0), toOffset: 2)
lists.numbers.remove(atOffsets: IndexSet(integer: 1))
print("string")
lists.text.append("!")
lists.text += "?"
print("assign a copy")
let copy = lists.numbers
lists.numbers = copy
print("simple appends")
for index in 0..<3 {
    lists.simple.append(index)
}
print(lists.numbers, lists.empty, lists.text, lists.simple)
