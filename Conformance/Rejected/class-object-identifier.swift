final class Store {
    var count = 0
}

let store = Store()
print(ObjectIdentifier(store) == ObjectIdentifier(store))
