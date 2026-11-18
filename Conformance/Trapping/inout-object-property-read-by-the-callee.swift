final class Tally {
    var count = 1
    var history: [Int] = []

    func addCount(_ value: inout Int) {
        value += count
    }
}

let tally = Tally()
var outside = 5
tally.addCount(&outside)
print("outside", outside)
print("before", tally.count)
tally.addCount(&tally.count)
print("after", tally.count)
