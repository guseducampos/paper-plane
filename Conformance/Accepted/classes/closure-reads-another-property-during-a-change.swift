final class Board {
    var cards = [1, 2, 3, 4, 5]
    var threshold = 3
    var removed = 0

    func prune() {
        cards.removeAll { card in
            card > threshold
        }
        removed = 5 - cards.count
    }

    func sortAround() {
        cards.sort { abs($0 - threshold) < abs($1 - threshold) }
    }
}

let board = Board()
board.sortAround()
print(board.cards)
board.prune()
print(board.cards, board.removed)
