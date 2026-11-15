var allInRange = true
for _ in 0..<200 {
    let a = Int.random(in: 0..<10)
    let b = Int.random(in: -5...5)
    let c = Double.random(in: 0..<1)
    let d = Double.random(in: 2.0...3.0)
    if !(0..<10).contains(a) || b < -5 || b > 5 || c < 0 || c >= 1 || d < 2 || d > 3 {
        allInRange = false
    }
}
print(allInRange)
print(Int.random(in: 4...4), Int.random(in: 7..<8))
var sawTrue = false
var sawFalse = false
for _ in 0..<200 {
    if Bool.random() { sawTrue = true } else { sawFalse = true }
}
print(sawTrue, sawFalse)
let items = [3, 1, 4, 1, 5, 9, 2, 6]
let shuffled = items.shuffled()
print(shuffled.count, shuffled.sorted() == items.sorted())
var deck = items
deck.shuffle()
print(deck.count, deck.sorted() == items.sorted(), items)
let picked = items.randomElement()
print(picked.map { items.contains($0) } ?? false)
let empty: [Int] = []
print(empty.randomElement() == nil, empty.shuffled())
let range = 0..<3
print(range.contains(Int.random(in: range)))
