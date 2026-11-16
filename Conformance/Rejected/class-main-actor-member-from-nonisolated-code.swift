@MainActor
final class Store {
    var count = 0
}

func read(_ store: Store) -> Int {
    store.count
}

print("never")
