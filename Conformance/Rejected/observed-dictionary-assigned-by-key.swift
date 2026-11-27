final class Cache {
    var scores: [String: Int] = [:] {
        didSet { print(scores.count) }
    }
}

let cache = Cache()
cache.scores["a"] = 1
