struct Pair {
    var a = 1, b = 2 {
        didSet { print("b", oldValue, b) }
    }
}
var pair = Pair()
pair.b = 3
print(pair.a, pair.b)
