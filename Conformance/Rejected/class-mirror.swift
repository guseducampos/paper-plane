final class Store {
    var count = 0
}

print(Mirror(reflecting: Store()).children.count)
