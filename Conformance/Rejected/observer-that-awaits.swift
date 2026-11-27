@MainActor func load() async -> Int { 1 }

@MainActor
final class Model {
    var count = 0 {
        didSet {
            let value = await load()
            print(value)
        }
    }
}
