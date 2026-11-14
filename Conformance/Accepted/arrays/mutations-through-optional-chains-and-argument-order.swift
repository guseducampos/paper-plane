struct Box {
    var items: [Int]
}

var box: Box? = Box(items: [1, 2, 3])
box?.items.removeAll { $0 > 1 }
print(box?.items ?? [])

func captured() {
    var local: Box? = Box(items: [4, 5, 6])
    let prune = {
        local?.items.removeAll { $0 > 4 }
    }
    prune()
    print(local?.items ?? [])
}
captured()

func trace(_ label: String, _ value: Int) -> Int {
    print(label)
    return value
}

var values = [10, 20]
values.insert(trace("value", 5), at: trace("index", 1))
print(values)
print(values.firstIndex(of: trace("needle", 20)) ?? -1)

var order: [Int] = []
values.removeAll { value in
    order.append(value)
    return value == 5
}
print(values, order)

func argumentFirst() {
    var names = ["a", "b"]
    func predicate() -> (String) -> Bool {
        names.append("c")
        return { $0 == "a" }
    }
    names.removeAll(where: predicate())
    print(names)
}
argumentFirst()
print([12, 3, 2].reduce(144, /))
