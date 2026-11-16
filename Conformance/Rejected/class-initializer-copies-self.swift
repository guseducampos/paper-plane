final class Counter {
    var count: Int

    init() {
        count = 1
        let alias = self
        count = 2
        print(alias.count)
    }
}

let counter = Counter()
print(counter.count)
