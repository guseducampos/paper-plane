struct Square {
    var side: Int
    var area: Int {
        return side * side
    }
}
var square = Square(side: 2)
square.area = 10
print(square.area)
