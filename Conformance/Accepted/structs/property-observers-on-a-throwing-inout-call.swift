struct Failure: Error {}

func add(_ list: inout [Int]) throws {
    list.append(1)
    throw Failure()
}

struct Holder {
    var items: [Int] = [] {
        willSet { print("holder will", newValue.count) }
        didSet { print("holder did", oldValue.count, items.count) }
    }
}

final class Store {
    var items: [Int] = [] {
        willSet { print("store will", newValue.count) }
        didSet { print("store did", oldValue.count, items.count) }
    }
}

func run() {
    var holder = Holder()
    do {
        try add(&holder.items)
    } catch {
        print("caught", holder.items.count)
    }
    let store = Store()
    do {
        try add(&store.items)
    } catch {
        print("caught", store.items.count)
    }
}
run()
