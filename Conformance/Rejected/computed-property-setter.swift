struct Halves {
    var value: Int
    var half: Int { get { value / 2 } set { value = newValue * 2 } }
}
var halves = Halves(value: 10)
halves.half = 3
print(halves.value)
