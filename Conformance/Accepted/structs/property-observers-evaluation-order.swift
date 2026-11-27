struct Row {
    var field = 0 {
        willSet { print("row willSet", newValue) }
        didSet { print("row didSet", oldValue, field) }
    }
}

final class Table {
    var rows = [Row(), Row()] {
        willSet { print("rows willSet") }
        didSet { print("rows didSet") }
    }
    var count = 0 {
        didSet { print("count didSet", count) }
    }
}

func index() -> Int {
    print("index")
    return 1
}

func value() -> Int {
    print("value")
    return 7
}

let table = Table()
table.rows[index()].field = value()
table.count = value()
table.count += value()
table.rows[index()].field += value()
