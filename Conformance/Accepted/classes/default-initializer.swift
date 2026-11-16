class Tally {
    var total = 0
    var history: [Int] = []
    var note: String?

    func record(_ value: Int) {
        total += value
        history.append(value)
        if value < 0 {
            note = "negative \(value)"
        }
    }
}

let tally = Tally()
tally.record(3)
tally.record(-2)
tally.record(5)
print(tally.total, tally.history, tally.note ?? "none")
let tallies = [Tally(), Tally()]
tallies[1].record(9)
print(tallies.map(\.total))
