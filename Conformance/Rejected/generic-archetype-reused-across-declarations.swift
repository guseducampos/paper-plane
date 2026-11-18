struct Page<Item> {
    let items: [Item]
}

struct Feed<T: Equatable> {
    let page: Page<T>
}

struct Cache<T> {
    let page: Page<T>

    func same() -> Bool {
        page.items[0] == page.items[1]
    }
}

let feed = Feed<Int>(page: Page<Int>(items: [1, 1]))
let cache = Cache<Int>(page: Page<Int>(items: [1, 2]))
print(feed.page.items.count)
print(cache.same())
