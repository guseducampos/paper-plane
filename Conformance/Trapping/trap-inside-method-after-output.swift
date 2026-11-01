struct Meter {
    var readings: [Int]

    func average() -> Int {
        var total = 0
        for reading in readings {
            total += reading
        }
        return total / readings.count
    }
}
let full = Meter(readings: [2, 4, 6])
let empty = Meter(readings: [])
print("average", full.average())
print("interpolated \(1 + 1) and \("text")")
print("average", empty.average())
print("unreachable")
