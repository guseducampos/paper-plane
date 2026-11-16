final class Tally {
    static let shared = Tally()
    var total = 0
}

Tally.shared.total += 1
print(Tally.shared.total)
