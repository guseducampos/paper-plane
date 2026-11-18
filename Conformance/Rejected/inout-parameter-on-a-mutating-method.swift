struct Pile {
    var items: [Int] = []

    mutating func take(from other: inout [Int]) {
        items.append(contentsOf: other)
        other = []
    }
}

var pile = Pile()
var spare = [1, 2]
pile.take(from: &spare)
print(pile.items, spare)
