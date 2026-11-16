final class Store {
    var items: [Int]

    init() {
        items = []
        load()
    }

    func load() {
        items.append(1)
    }
}

print(Store().items)
