@MainActor
final class Store {
    var items: [String] = [] {
        didSet {
            print("items", items)
            save()
        }
    }
    var saves = 0
    var query = "" {
        didSet {
            Task {
                print("task saw", query)
            }
        }
    }

    func save() {
        saves += 1
        print("saved", saves)
    }
}

@MainActor
func run() async {
    let store = Store()
    store.items.append("a")
    store.items = ["b", "c"]
    store.query = "q"
    try? await Task.sleep(nanoseconds: 20_000_000)
    print(store.saves)
}

await run()
