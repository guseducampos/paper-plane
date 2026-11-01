func shout(_ text: String) {
    print(text.uppercased())
}
func maybeShout(_ text: String, _ enabled: Bool) {
    guard enabled else {
        return
    }
    shout(text)
}
func explicitVoid() -> Void {
    print("explicit void")
}
func implicitReturn(_ x: Int) -> Int {
    x * 2
}
func ternaryReturn(_ x: Int) -> String {
    x > 0 ? "positive" : "not positive"
}
func multipleReturns(_ x: Int) -> Int {
    if x < 0 {
        return -1
    }
    if x == 0 {
        return 0
    }
    return 1
}
func returnInLoop(_ limit: Int) -> Int {
    var i = 0
    while true {
        if i * i > limit {
            return i
        }
        i += 1
    }
}
func earlyReturnFromFor(_ items: [Int], _ target: Int) -> Int {
    var position = 0
    for item in items {
        if item == target {
            return position
        }
        position += 1
    }
    return -1
}
shout("quiet")
maybeShout("loud", true)
maybeShout("silent", false)
explicitVoid()
print(implicitReturn(21))
print(ternaryReturn(5), ternaryReturn(-5))
print(multipleReturns(-9), multipleReturns(0), multipleReturns(9))
print(returnInLoop(50))
print(earlyReturnFromFor([5, 6, 7], 7), earlyReturnFromFor([5, 6, 7], 9))
