@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

final class Plain {
    var count = 0
}

@MainActor final class Store {
    static let plain = Plain()
}

Tally.shared.total += 2
Store.plain.count += 3
print(Tally.shared.total, Store.plain.count)
