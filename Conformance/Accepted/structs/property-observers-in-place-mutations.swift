struct Item {
    var name: String
    var done = false
}

struct Profile {
    var name = "a"
    var age = 1
}

func increment(_ value: inout Int) {
    value += 10
}

struct Store {
    var items: [Item] = [] {
        willSet { print("items willSet", items.count, "->", newValue.count) }
        didSet { print("items didSet", oldValue.map(\.name), "->", items.map(\.name)) }
    }
    var count = 0 {
        didSet { print("count didSet", oldValue, count) }
    }
    var flag = false {
        didSet { print("flag didSet", oldValue, flag) }
    }
    var profile = Profile() {
        didSet { print("profile didSet", oldValue.name, oldValue.age, "->", profile.name, profile.age) }
    }
    var maybe: Profile? = nil {
        didSet { print("maybe didSet", oldValue?.name ?? "nil", "->", maybe?.name ?? "nil") }
    }
    var numbers: [Int] = [3, 1, 2] {
        didSet { print("numbers didSet", oldValue, "->", numbers) }
    }
    var text = "" {
        didSet { print("text didSet", oldValue, "->", text) }
    }
}

var store = Store()
print("append")
store.items.append(Item(name: "one"))
store.items.append(Item(name: "two"))
print("element field")
store.items[0].done = true
print("element")
store.items[1] = Item(name: "three")
print("insert and remove")
store.items.insert(Item(name: "zero"), at: 0)
_ = store.items.remove(at: 1)
_ = store.items.removeLast()
print("compound")
store.count += 1
store.count -= 3
store.count *= 4
print("toggle")
store.flag.toggle()
print("inout")
increment(&store.count)
print("nested field")
store.profile.name = "b"
store.profile.age += 1
print("optional chain nil")
store.maybe?.name = "x"
print("optional chain value")
store.maybe = Profile()
store.maybe?.name = "y"
print("sort")
store.numbers.sort()
store.numbers.removeAll { $0 == 2 }
store.numbers.swapAt(0, 1)
store.numbers += [7, 8]
store.numbers.removeAll()
print("string")
store.text += "hi"
store.text.append("!")
print("inout again")
increment(&store.count)
print(store.items.map(\.name), store.count, store.flag, store.profile.name, store.maybe?.name ?? "nil", store.numbers, store.text)
