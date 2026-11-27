struct Clamp {
    var value = 0 {
        didSet {
            print("didSet", oldValue, value)
            if value < 0 {
                value = 0
            }
            if value > 10 {
                reset()
            }
        }
    }
    var depth = 0
    var steps: [Int] = [] {
        willSet {
            print("steps willSet", steps, newValue)
            if newValue.count > 3 {
                steps = []
            }
        }
        didSet {
            print("steps didSet", steps)
        }
    }

    mutating func reset() {
        depth += 1
        print("reset", depth)
        value = 5
    }
}

var clamp = Clamp()
clamp.value = -4
print(clamp.value)
clamp.value = 20
print(clamp.value, clamp.depth)
clamp.steps = [1, 2, 3, 4]
print(clamp.steps)
