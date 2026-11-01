func run() {
    var value = 1
    let readValue = { value }
    let increment = { value += 1 }
    print(readValue())
    increment()
    increment()
    print(readValue())
    value = 100
    print(readValue())
    increment()
    print(value)
    var text = "a"
    let append = { (suffix: String) in text += suffix }
    append("b")
    append("c")
    print(text)
    var items: [Int] = []
    let add = { (item: Int) in items.append(item) }
    add(1)
    add(2)
    print(items)
    items.append(3)
    add(4)
    print(items)
}
run()
