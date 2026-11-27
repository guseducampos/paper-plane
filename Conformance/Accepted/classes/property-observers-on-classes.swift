struct Entry {
    var title: String
    var done = false
}

final class Model {
    var query = "" {
        didSet {
            print("query", oldValue, "->", query)
            filter()
        }
    }
    var entries: [Entry] = [] {
        willSet { print("entries willSet", entries.count, newValue.count) }
        didSet { print("entries didSet", oldValue.count, entries.count) }
    }
    var visible: [String] = []
    var count: Int {
        didSet {
            print("count", oldValue, count)
            if count < 0 { count = 0 }
        }
    }
    var log: [String] = [] {
        didSet { print("log", log.count) }
    }

    init(count: Int) {
        self.count = count
        self.query = "init"
        entries = [Entry(title: "first")]
    }

    func filter() {
        visible = entries.filter { query.isEmpty || $0.title.contains(query) }.map(\.title)
        log.append("filtered \(visible.count)")
    }

    func add(_ title: String) {
        entries.append(Entry(title: title))
        filter()
    }
}

let model = Model(count: -1)
print("after init", model.count, model.query, model.entries.count, model.log)
model.count = -3
print(model.count)
model.add("second")
model.query = "sec"
print(model.visible)
model.entries[0].done = true
model.entries[1].title += "!"
let alias = model
alias.query = ""
print(model.visible, model.log)
