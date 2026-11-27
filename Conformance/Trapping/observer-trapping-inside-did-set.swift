struct Scores {
    var values: [Int] = [] {
        willSet { print("will", newValue.count) }
        didSet {
            print("did", values.count)
            print(values[values.count])
        }
    }
}

var scores = Scores()
scores.values.append(1)
print("unreachable")
