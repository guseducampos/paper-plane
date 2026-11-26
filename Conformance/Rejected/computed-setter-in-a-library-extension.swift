extension Int {
    var half: Int {
        get { self / 2 }
        set { self = newValue * 2 }
    }
}
var value = 8
value.half = 3
print(value)
