final class Store {
    var items: [Int] = [] {
        willSet { print("willSet", newValue.count) }
    }
}
func add(_ list: inout [Int], peeking store: Store) {
    print("inside sees", store.items.count)
    list.append(1)
}
func run() {
    let store = Store()
    add(&store.items, peeking: store)
    print(store.items.count)
}
run()
