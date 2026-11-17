let scores = [1, 2, 3]

struct Board {
    var doubled = scores.map { $0 * 2 }
}

print(Board().doubled)
