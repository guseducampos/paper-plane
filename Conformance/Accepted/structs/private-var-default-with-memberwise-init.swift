struct P {
    private var x = 1
    var y = 2
    var total: Int { x + y }
}
print(P(y: 3).total)
