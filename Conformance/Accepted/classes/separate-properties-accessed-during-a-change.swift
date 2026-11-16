struct Counter {
    var value = 0

    mutating func add(_ amount: Int) {
        value += amount
    }
}

final class Board {
    var counter = Counter()
    var step = 5
    var names = ["a"]

    func advance() {
        counter.add(step)
        names.append("b\(step)")
        counter.value += names.count
    }
}

let board = Board()
board.advance()
print(board.counter.value, board.names)
