extension Int {
    mutating func double() {
        self *= 2
    }
}
var value = 2
value.double()
print(value)
