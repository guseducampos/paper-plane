final class Tally {
    var count = 2
}

func addCount(_ value: inout Int, _ tally: Tally) {
    value += tally.count
}

let tally = Tally()
print("before", tally.count)
addCount(&tally.count, tally)
print("after", tally.count)
