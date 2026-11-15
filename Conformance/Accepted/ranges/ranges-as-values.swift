let hours = (0..<24).map { $0 * 2 }
print(hours.count, hours.prefix(3).map { $0 + 1 })
print(Array(0..<5), Array(1...3), Array(3..<3))
print((1...5).reversed().map { $0 }, Array((0..<4).reversed()))
let evens = (0..<10).filter { $0 % 2 == 0 }
print(evens)
let pairs = (1...3).flatMap { [$0, $0 * 10] }
print(pairs)
print((1...4).reduce(0, +), (1...4).contains(4), (1..<4).contains(4), (0..<0).isEmpty, (5...5).count)
let window = 2..<6
print(window.lowerBound, window.upperBound, window.count, window.contains(3), window.contains(6), window.isEmpty)
for index in window {
    print("at", index)
}
let closed = 1...3
var total = 0
for value in closed where value != 2 {
    total += value
}
print(total, closed.map { String($0) }.joined(separator: "-"))
print((Int.min...Int.max).isEmpty, (Int.min..<Int.max).isEmpty, (3..<3).isEmpty)
let n = 4
print((0..<n).map { $0 * $0 }, (0..<n).allSatisfy { $0 < n }, (0..<n).first { $0 > 1 } ?? -1)
print((0..<n).min() ?? -1, (0..<n).max() ?? -1, (0..<n).sorted { $0 > $1 })
