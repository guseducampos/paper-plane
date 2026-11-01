let explicit = { (a: Int, b: Int) -> Int in
    return a + b
}
let inferred: (Int, Int) -> Int = { a, b in a * b }
let singleExpression = { (x: Int) -> Int in x * x }
let noParameters = { () -> String in "none" }
let voidClosure = { print("void closure ran") }
let immediate = { 6 * 7 }()
let immediateWithArgument = { (x: Int) -> Int in x + 1 }(41)
let returnsClosure: (Int) -> (Int) -> Int = { a in { b in a - b } }
let multiStatement = { (n: Int) -> Int in
    var total = 0
    var i = 1
    while i <= n {
        total += i
        i += 1
    }
    return total
}
print(explicit(2, 3))
print(inferred(4, 5))
print(singleExpression(9))
print(noParameters())
voidClosure()
print(immediate)
print(immediateWithArgument)
print(returnsClosure(10)(3))
print(multiStatement(10))
let optionalResult: (Int) -> Int? = { $0 > 0 ? $0 : nil }
print(optionalResult(5))
print(optionalResult(-5))
let boolean: (Int) -> Bool = { x in x % 2 == 0 }
print(boolean(2), boolean(3))
let ignoring: (Int) -> Int = { _ in 7 }
print(ignoring(1))
